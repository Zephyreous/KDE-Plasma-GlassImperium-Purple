// Calendario que se abre al hacer clic en la hora. Ventana propia sobre la barra, con el mismo
// fondo que el lanzador: cristal, lava de la paleta y desenfoque de KWin detrás.
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import org.kde.layershell as LayerShell
import org.kde.kirigami as Kirigami

Window {
    id: calendarPopup
    // La píldora (Island) que lo abre: aporta la hora, el mes y el estado.
    required property var pill
    // Separación entre la píldora y el borde inferior (la asigna Main.qml).
    property int pillGap: 0
    readonly property int bottomMargin: 84 + pillGap

    visible: pill.calendarOpen
    color: "transparent"
    flags: Qt.FramelessWindowHint
    width: 300
    height: 320

    LayerShell.Window.anchors: LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.scope: "dynamicmenu-calendar"
    LayerShell.Window.keyboardInteractivity: visible ? LayerShell.Window.KeyboardInteractivityOnDemand : LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.margins.bottom: bottomMargin
    // Centrado sobre la hora, sin salirse de la pantalla.
    LayerShell.Window.margins.left: Math.max(8, Math.min(Screen.width - width - 8, Math.round(pill.clockCenter - width / 2)))

    // Pierde el foco cuando otra ventana (o un clic fuera) lo toma: se cierra.
    property bool wasActive: false
    onActiveChanged: {
        if (active)
            wasActive = true;
        else if (wasActive && visible)
            pill.calendarOpen = false;
    }
    onVisibleChanged: {
        blurHelper.enableBlur(calendarPopup, visible, 24);
        wasActive = false;
        if (visible) {
            requestActivate();
            keyCatcher.forceActiveFocus();
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: pill.calendarOpen = false
    }

    Item {
        id: panel
        anchors.fill: parent
        clip: true

        // Mismo cristal que el lanzador: refracta los bordes y deja ver el desenfoque del fondo.
        GlassSurface {
            anchors.fill: parent
            cornerRadius: 24
            sampleBackdrop: 0.0
            edgeDepth: 40
            refraction: 22
            blurMix: 0.3
            tintColor: "#2A1830"
            tintStrength: 0.60
            coverage: 0.60
            rimWidth: 1.4
        }

        // Lámpara de lava, igual que en el lanzador.
        Item {
            id: lava
            anchors.fill: parent
            clip: true
            opacity: 0.32
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 64
            }

            component Blob: Rectangle {
                required property real fromX
                required property real toX
                required property real fromY
                required property real toY
                required property int period
                radius: width / 2
                opacity: 0.55
                x: fromX
                y: fromY
                SequentialAnimation on x {
                    loops: Animation.Infinite
                    NumberAnimation { to: toX; duration: period; easing.type: Easing.InOutSine }
                    NumberAnimation { to: fromX; duration: period; easing.type: Easing.InOutSine }
                }
                SequentialAnimation on y {
                    loops: Animation.Infinite
                    NumberAnimation { to: toY; duration: period * 1.3; easing.type: Easing.InOutSine }
                    NumberAnimation { to: fromY; duration: period * 1.3; easing.type: Easing.InOutSine }
                }
            }

            Blob {
                width: lava.width * 0.55; height: width
                color: "#BF40FA"
                fromX: -width * 0.2; toX: lava.width * 0.5
                fromY: lava.height * 0.1; toY: lava.height * 0.45
                period: 9000
            }
            Blob {
                width: lava.width * 0.45; height: width
                color: "#4928C2"
                fromX: lava.width * 0.55; toX: lava.width * 0.05
                fromY: lava.height * 0.6; toY: lava.height * 0.15
                period: 11000
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: calendarPopup.pill.timeText
                color: "#E3D9FC"
                font.pixelSize: Kirigami.Units.gridUnit * 2.2
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: calendarPopup.pill.calendarTitle
                color: "#E3D9FC"
                opacity: 0.75
                font.pixelSize: Kirigami.Units.gridUnit * 0.8
            }
            Grid {
                id: calGrid
                columns: 7
                width: parent.width
                Repeater {
                    model: 7
                    Text {
                        required property int index
                        width: calGrid.width / 7
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().standaloneDayName((index + 1) % 7, 1)
                        color: "#E3D9FC"
                        opacity: 0.6
                        font.pixelSize: Kirigami.Units.gridUnit * 0.6
                    }
                }
                Repeater {
                    model: calendarPopup.pill.calendarCells
                    Item {
                        required property int modelData
                        width: calGrid.width / 7
                        height: 28
                        Rectangle {
                            visible: modelData === calendarPopup.pill.calendarToday
                            anchors.centerIn: parent
                            width: 26; height: 26; radius: 13
                            color: "#4928C2"
                        }
                        Text {
                            anchors.centerIn: parent
                            text: modelData > 0 ? modelData : ""
                            color: "#E3D9FC"
                            font.pixelSize: Kirigami.Units.gridUnit * 0.7
                            font.bold: modelData === calendarPopup.pill.calendarToday
                        }
                    }
                }
            }
        }
    }
}
