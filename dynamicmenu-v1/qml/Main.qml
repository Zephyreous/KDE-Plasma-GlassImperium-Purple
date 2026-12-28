// Ventana de la barra: ocupa el ancho inferior de la pantalla y reserva su alto (exclusionZone).
// Solo la píldora recibe el ratón (BarMask); el resto es transparente y deja pasar los clics.
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

Window {
    id: bar

    // Separación en píxeles entre la píldora y el borde inferior de la pantalla.
    readonly property int bottomGap: 20
    // Se muestra al final de la carga, cuando ya tiene tamaño (si no, el compositor rechaza la capa).
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint

    width: Screen.width
    // Más alta que la píldora: los menús se abren hacia arriba dentro de esta ventana.
    height: 360

    LayerShell.Window.anchors: LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    // 0: la barra flota sobre las ventanas maximizadas en vez de reservarles un hueco abajo.
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.scope: "dynamicmenu"
    // Solo tiene foco mientras hay un menú abierto: así se cierra al hacer clic fuera.
    LayerShell.Window.keyboardInteractivity: island.holdOpen ? LayerShell.Window.KeyboardInteractivityOnDemand : LayerShell.Window.KeyboardInteractivityNone
    onActiveChanged: if (!active) island.closeMenus()

    // Fondo del escritorio (mismo video que el wallpaper) para el cristal de la píldora.
    Backdrop {
        id: desktopBackdrop
        anchors.fill: parent
        screenOffsetX: 0
        screenOffsetY: Screen.height - bar.height
    }

    Island {
        id: island
        backdrop: desktopBackdrop
        // Centrada: al expandirse crece hacia los dos lados y el cursor se queda dentro.
        x: Math.round((bar.width - width) / 2)
        y: bar.height - height - bar.bottomGap
        width: implicitWidth
        height: implicitHeight
        onXChanged: bar.updateMask()
        onWidthChanged: bar.updateMask()
        onHeightChanged: bar.updateMask()
        onYChanged: bar.updateMask()
        keepOpen: launcher.visible
        onRevealedChanged: bar.updateMask()
        onAutoHideChanged: bar.updateMask()
        onHoldOpenChanged: {
            bar.updateMask();
            if (island.holdOpen)
                bar.requestActivate();
        }
    }

    // Zona que recibe el ratón: la píldora, o toda la ventana mientras hay un menú abierto.
    function updateMask() {
        if (island.holdOpen) {
            barMask.apply(bar, 0, 0, bar.width, bar.height);
        } else if (island.autoHide && !island.revealed) {
            // Escondida: solo la franja inferior, para que el puntero pueda hacerla salir.
            barMask.apply(bar, island.x, bar.height - stripHover.height, island.width, stripHover.height);
        } else if (island.autoHide) {
            // Visible en modo ventana completa: la píldora y el hueco hasta el borde inferior.
            barMask.apply(bar, island.x, island.y, island.width, island.height + bar.bottomGap);
        } else {
            barMask.apply(bar, island.x, island.y, island.width, island.height);
        }
    }

    // Franja inferior: con la barra escondida, el puntero aquí la hace salir.
    MouseArea {
        id: stripHover
        x: island.x
        y: bar.height - height
        width: island.width
        height: 6
        hoverEnabled: true
        onContainsMouseChanged: island.stripNear = containsMouse
    }

    // Brillo en el borde inferior mientras la barra está escondida (con la animación de aparición).
    readonly property bool glowShown: island.autoHide && !island.revealed
    Rectangle {
        id: glowHalo
        x: island.x
        y: bar.height - height
        width: island.width
        height: 26
        opacity: bar.glowShown ? 0.55 : 0
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: "#BF40FA" }
        }
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        id: glowCore
        x: island.x + Math.round(island.width * 0.2)
        y: bar.height - height
        width: Math.round(island.width * 0.6)
        height: 2
        color: "#E3D9FC"
        opacity: bar.glowShown ? 0.9 : 0
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    }

    Component.onCompleted: {
        visible = true;
        updateMask();
    }

    // Lanzador: la tecla Windows (atajo global) y el clic en la píldora lo abren o lo cierran.
    // Abrir el lanzador cierra el calendario, y al revés.
    Connections {
        target: launcher
        function onVisibleChanged() {
            if (launcher.visible)
                island.calendarOpen = false;
        }
    }

    // Capa transparente a pantalla completa: un clic fuera cierra el lanzador y el calendario.
    // Va debajo de los dos (son overlay) y encima de la barra; solo está visible mientras hay uno abierto.
    Window {
        id: dismissCatcher
        visible: launcher.visible || island.calendarOpen
        color: "transparent"
        flags: Qt.FramelessWindowHint
        width: Screen.width
        height: Screen.height

        LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
        LayerShell.Window.layer: LayerShell.Window.LayerTop
        LayerShell.Window.exclusionZone: 0
        LayerShell.Window.scope: "dynamicmenu-dismiss"
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone

        MouseArea {
            anchors.fill: parent
            onPressed: {
                launcher.hide();
                island.calendarOpen = false;
            }
        }
    }

    CalendarPopup {
        id: calendarPopup
        pill: island
        pillGap: bar.bottomGap
    }

    Launcher {
        id: launcher
        pillGap: bar.bottomGap
    }

    Connections {
        target: launcherShortcut
        function onActivated() { launcher.toggle() }
    }

    Connections {
        target: island
        function onMenuRequested() { launcher.toggle() }
    }
}
