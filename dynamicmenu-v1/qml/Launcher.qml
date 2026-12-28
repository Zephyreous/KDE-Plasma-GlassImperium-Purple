// Lanzador de apps (sustituye al menú de Kickoff). Ventana propia sobre la barra, con el fondo
// de lava de la paleta. Columna de categorías a la izquierda, buscador y cuadrícula a la derecha.
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.layershell as LayerShell
import org.kde.kirigami as Kirigami

Window {
    id: launcher
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint
    width: 780
    height: 540

    LayerShell.Window.anchors: LayerShell.Window.AnchorBottom
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.scope: "dynamicmenu-launcher"
    LayerShell.Window.keyboardInteractivity: visible ? LayerShell.Window.KeyboardInteractivityOnDemand : LayerShell.Window.KeyboardInteractivityNone
    // Separación entre la píldora y el borde inferior (la asigna Main.qml).
    property int pillGap: 0
    readonly property int bottomMargin: 84 + pillGap
    LayerShell.Window.margins.bottom: bottomMargin

    // Nombres de categoría (en inglés) con su icono del tema.
    readonly property var categoryIcons: ({
        "Favorites": "bookmarks",
        "Frequently Used": "view-statistics",
        "Recently Used": "document-open-recent",
        "All": "applications-all",
        "Internet": "applications-internet",
        "Office": "applications-office",
        "Graphics": "applications-graphics",
        "Multimedia": "applications-multimedia",
        "Development": "applications-development",
        "Games": "applications-games",
        "Utilities": "applications-utilities",
        "System": "applications-system",
        "Settings": "preferences-system"
    })

    function toggle() {
        if (visible) {
            hide();
        } else {
            search.text = "";
            appModel.category = "Favorites";
            if (appModel.count() === 0)
                appModel.category = "All";
            categories.currentIndex = Math.max(0, categories.model.indexOf(appModel.category));
            show();
            search.forceActiveFocus();
        }
    }

    onActiveChanged: if (!active && visible) hide()

    // Pide a KWin que desenfoque lo que hay detrás de esta ventana (el escritorio y las ventanas).
    onVisibleChanged: blurHelper.enableBlur(launcher, visible, 24)

    Item {
        id: panel
        anchors.fill: parent
        clip: true

        // Cristal: refracta el fondo en los bordes y lo desenfoca en el centro.
        GlassSurface {
            anchors.fill: parent
            cornerRadius: 24
            sampleBackdrop: 0.0
            edgeDepth: 40
            refraction: 22
            blurMix: 0.3
            tintColor: "#2A1830"
            // Tinte 60 % y cobertura 60 %: se ve ~40 % del desenfoque de lo que hay detrás.
            tintStrength: 0.60
            coverage: 0.60
            rimWidth: 1.4
        }

        // Lámpara de lava: blobs de la paleta difuminados, dentro del cristal.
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

        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 18

            // Categorías (columna izquierda).
            ListView {
                id: categories
                Layout.preferredWidth: 190
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: appModel.availableCategories()
                currentIndex: 0

                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    width: categories.width
                    height: 36
                    radius: 10
                    color: categories.currentIndex === index ? "#4928C2" : (catHover.hovered ? "#3A2145" : "transparent")

                    HoverHandler { id: catHover }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        Kirigami.Icon {
                            source: launcher.categoryIcons[modelData] ?? "applications-other"
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                        }
                        Text {
                            text: modelData
                            color: categories.currentIndex === index ? "#FFFFFF" : "#E3D9FC"
                            font.pixelSize: 14
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                    TapHandler {
                        onTapped: {
                            categories.currentIndex = index;
                            search.text = "";
                            appModel.category = modelData;
                            grid.currentIndex = 0;
                        }
                    }
                }
            }

            // Buscador y cuadrícula de apps (derecha).
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                QQC2.TextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Search applications"
                    color: "#E3D9FC"
                    placeholderTextColor: "#7D7394"
                    background: Rectangle {
                        radius: 12
                        color: "#1A0F1E"
                        border.color: "#5B2A62"
                    }
                    onTextChanged: appModel.filter = text
                    Keys.onReturnPressed: { appModel.launch(0); launcher.hide() }
                    Keys.onEscapePressed: launcher.hide()
                }

                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: 120
                    cellHeight: 112
                    model: appModel
                    currentIndex: 0

                    delegate: Item {
                        required property string name
                        required property string icon
                        required property bool favorite
                        required property int index
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 14
                            color: grid.currentIndex === index ? "#4928C2" : (hover.hovered ? "#3A2145" : "transparent")
                        }
                        HoverHandler { id: hover }
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon {
                                source: icon
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 52
                                Layout.preferredHeight: 52
                            }
                            Text {
                                text: name
                                color: "#E3D9FC"
                                font.pixelSize: 13
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                Layout.preferredWidth: grid.cellWidth - 16
                            }
                        }
                        // Estrella si es favorita.
                        Kirigami.Icon {
                            visible: favorite
                            source: "starred-symbolic"
                            width: 14; height: 14
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 10
                            anchors.rightMargin: 12
                        }
                        TapHandler {
                            acceptedButtons: Qt.LeftButton
                            onTapped: { appModel.launch(index); launcher.hide() }
                        }
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: favMenu.openFor(index, favorite, parent)
                        }
                    }

                    Keys.onReturnPressed: { appModel.launch(currentIndex); launcher.hide() }
                    Keys.onEscapePressed: launcher.hide()
                }
            }
        }
    }

    // Menú de clic derecho: añadir o quitar de favoritos.
    BarMenu {
        id: favMenu
        parent: panel
        property int targetRow: -1
        function openFor(row, isFav, item) {
            targetRow = row;
            favToggle.text = isFav ? "Remove from Favorites" : "Add to Favorites";
            const p = item.mapToItem(panel, item.width / 2, item.height / 2);
            popup(p.x, p.y);
        }
        BarMenuItem {
            id: favToggle
            onTriggered: appModel.toggleFavorite(favMenu.targetRow)
        }
    }
}
