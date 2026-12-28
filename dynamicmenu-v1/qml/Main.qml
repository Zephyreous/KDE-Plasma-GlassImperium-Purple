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
    LayerShell.Window.layer: LayerShell.Window.LayerTop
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
        onHoldOpenChanged: {
            bar.updateMask();
            if (island.holdOpen)
                bar.requestActivate();
        }
    }

    // Zona que recibe el ratón: la píldora, o toda la ventana mientras hay un menú abierto.
    function updateMask() {
        if (island.holdOpen)
            barMask.apply(bar, 0, 0, bar.width, bar.height);
        else
            barMask.apply(bar, island.x, island.y, island.width, island.height);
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
