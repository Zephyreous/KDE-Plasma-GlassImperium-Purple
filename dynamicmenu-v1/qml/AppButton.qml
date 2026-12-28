// SPDX-License-Identifier: GPL-2.0-or-later
// Una app de la píldora: icono, punto si está abierta, y las acciones básicas de la barra de tareas.
// Estructura: `app` ocupa un hueco fijo en la fila (no se mueve); `visual` es lo que se anima y arrastra.
import QtQuick
import "Timing.js" as Timing
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

Item {
    id: app

    // Roles del TasksModel de la píldora (ventanas y lanzadores).
    required property var model
    required property int row
    required property TaskManager.TasksModel tasksModel
    required property bool expanded
    required property real iconSize
    // Posición del puntero en las coordenadas de la fila (-1 = fuera). Alimenta el efecto magnético.
    required property real pointerX
    // Lista de lanzadores anclados (urls), para saber si esta app ya está anclada.
    required property var pinned

    signal pinToggled(string url)
    // Soltar una ancla arrastrada: se pasa su centro en la fila para calcular el nuevo sitio.
    signal moveRequested(string url, real centerX)
    // Avisa a la píldora de que hay un menú abierto (así no se contrae mientras se usa).
    signal menuOpenChanged(bool open)

    // Píldora donde se contrae la app al minimizarla: KWin anima hacia aquí.
    property Item pillItem

    // Publica la geometría del destino para que la animación de minimizar/restaurar apunte a la píldora.
    function publishGeometry() {
        if (!pillItem || !idx.valid)
            return;
        const g = pillItem.mapToGlobal(0, 0);
        tasksModel.requestPublishDelegateGeometry(idx, Qt.rect(g.x, g.y, pillItem.width, pillItem.height), app);
    }
    Component.onCompleted: publishGeometry()
    onIdxChanged: publishGeometry()
    Connections {
        target: app.pillItem
        ignoreUnknownSignals: true
        function onXChanged() { app.publishGeometry(); }
        function onYChanged() { app.publishGeometry(); }
        function onWidthChanged() { app.publishGeometry(); }
        function onHeightChanged() { app.publishGeometry(); }
    }

    property real dragOffset: 0
    // Mientras se arrastra, la app sigue al puntero (sin animar). Al soltarla, se desliza a su nuevo sitio.
    Behavior on dragOffset { enabled: !app.dragging; NumberAnimation { duration: Timing.dragReleaseMs; easing.type: Easing.OutCubic } }
    // Reordenado: si la app cambia de sitio en la fila, parte de su posición anterior y se desliza al nuevo sitio.
    property real prevX: x
    property real shift: 0
    NumberAnimation {
        id: reflow
        target: app
        property: "shift"
        to: 0
        duration: Timing.reflowMs
        easing.type: Easing.OutCubic
    }
    onXChanged: {
        if (app.pillItem && app.pillItem.reordering) {
            if (app.dragging) {
                // La app arrastrada cambió de hueco: compensa para que siga bajo el puntero.
                app.dragOffset += app.prevX - app.x;
            } else {
                reflow.stop();
                app.shift = app.prevX - app.x;
                reflow.restart();
            }
        }
        app.prevX = app.x;
    }
    property bool dragging: false
    property bool suppressClick: false
    property real grabOffset: 0

    readonly property bool open: model.IsWindow === true
    readonly property var idx: tasksModel.index(row, 0)
    // El modelo devuelve un QUrl: se pasa a texto para compararlo con la lista de anclados.
    readonly property string launcherUrl: String(model.LauncherUrlWithoutIcon ?? "")
    readonly property bool isPinned: launcherUrl.length > 0 && pinned.indexOf(launcherUrl) >= 0

    // Se muestra si está abierta, o si la píldora está expandida (entonces todas las ancladas).
    readonly property bool shown: open || expanded

    // Hueco en la fila: se anima al aparecer y al desaparecer.
    readonly property real fullSlot: iconSize + Kirigami.Units.smallSpacing * 2
    property real slotWidth: shown ? fullSlot : 0
    Behavior on slotWidth { NumberAnimation { duration: app.shown ? Timing.appsRevealMs : Timing.appsHideMs; easing.type: Easing.OutCubic } }
    Layout.preferredWidth: slotWidth
    Layout.fillHeight: true
    // Sigue en la fila mientras se anima; cuando el hueco llega a 0 deja de ocupar espacio.
    visible: slotWidth > 0.5

    // Efecto magnético: cuanto más cerca está el puntero, más grande.
    readonly property real magnet: {
        if (!expanded || pointerX < 0 || dragging)
            return 1;
        const d = Math.abs(pointerX - (app.x + app.width / 2));
        return 1 + 0.35 * Math.max(0, 1 - d / 56);
    }

    // Parte visual: aquí van el arrastre, la escala y la opacidad. No recibe ratón.
    Item {
        id: visual
        anchors.centerIn: parent
        width: app.iconSize
        height: app.iconSize
        transform: Translate { x: app.dragOffset + app.shift }
        z: app.dragging ? 5 : 0
        opacity: app.shown ? 1 : 0
        scale: (app.shown ? 1 : 0.6) * app.magnet

        Behavior on opacity { NumberAnimation { duration: app.shown ? Timing.appsRevealMs : Timing.appsHideMs; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Timing.scaleMs; easing.type: Easing.OutCubic } }

        Kirigami.Icon {
            id: icon
            anchors.fill: parent
            source: app.model.decoration
            active: mouse.containsMouse
        }

        // Punto blanco bajo la app abierta.
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: icon.bottom
            anchors.topMargin: 1
            width: 5
            height: 5
            radius: 2.5
            color: "#E3D9FC"
            visible: app.open
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        property real startX: 0

        onPressed: ev => {
            // Punto de agarre: distancia entre el puntero y el centro del icono, para no dar un salto al arrastrar.
            const p = mapToItem(app.parent, ev.x, 0).x;
            startX = p;
            app.grabOffset = p - (app.x + app.width / 2);
            app.dragging = false;
            app.suppressClick = false;
        }
        onPositionChanged: ev => {
            if (!pressed || ev.buttons !== Qt.LeftButton)
                return;
            const p = mapToItem(app.parent, ev.x, 0).x;
            // Cualquier app se puede arrastrar. Una ventana sin anclar se ancla al empezar a moverla.
            if (!app.dragging && Math.abs(p - startX) > 8) {
                if (!app.isPinned && app.launcherUrl.length > 0)
                    app.pinToggled(app.launcherUrl);
                app.dragging = true;
            }
            if (app.dragging) {
                // Posición del icono = puntero - agarre. Se recalcula en cada movimiento, así un reordenado no lo desplaza.
                const want = p - app.grabOffset - (app.x + app.width / 2);
                app.dragOffset = want;
                // Reordena en vivo: las demás apps se corren mientras la sostienes.
                app.moveRequested(app.launcherUrl, app.x + app.width / 2 + app.dragOffset);
            }
        }
        onReleased: ev => {
            if (app.dragging) {
                app.dragging = false;
                app.dragOffset = 0;
                app.suppressClick = true;
            }
        }
        onClicked: ev => {
            if (app.suppressClick) {
                app.suppressClick = false;
                return;
            }
            if (ev.button === Qt.RightButton) {
                menu.popup();
            } else if (ev.button === Qt.MiddleButton) {
                app.tasksModel.requestNewInstance(app.idx);
            } else if (app.open && app.model.IsActive && !app.model.IsMinimized) {
                // Clic en la app activa: la minimiza, como la barra de tareas.
                app.tasksModel.requestToggleMinimized(app.idx);
            } else {
                // Abierta o lanzador: la activa o la lanza.
                app.tasksModel.requestActivate(app.idx);
            }
        }
    }

    QQC2.ToolTip {
        visible: mouse.containsMouse && app.expanded && !app.dragging
        text: app.model.display ?? ""
        delay: 400
    }

    BarMenu {
        id: menu
            // Colores de la marca fijos (el tema de Kirigami no siempre llega a la ventana del menú).
            Kirigami.Theme.inherit: false
            Kirigami.Theme.backgroundColor: "#2A1830"
            Kirigami.Theme.textColor: "#E3D9FC"
            Kirigami.Theme.highlightColor: "#4928C2"
            Kirigami.Theme.highlightedTextColor: "#E3D9FC"
            // Colores de la marca fijos: el menú no depende de la paleta del sistema.
            palette.window: "#2A1830"
            palette.base: "#2A1830"
            palette.text: "#E3D9FC"
            palette.windowText: "#E3D9FC"
            palette.highlight: "#4928C2"
            palette.highlightedText: "#E3D9FC"
            palette.buttonText: "#E3D9FC"
        onAboutToShow: app.menuOpenChanged(true)
        onClosed: app.menuOpenChanged(false)

        BarMenuItem {
            text: "Nueva ventana"
            onTriggered: app.tasksModel.requestNewInstance(app.idx)
        }
        BarMenuItem {
            text: app.isPinned ? "Desanclar" : "Anclar"
            onTriggered: app.pinToggled(app.launcherUrl)
        }
        QQC2.MenuSeparator {
            visible: app.open
        }
        BarMenuItem {
            text: "Cerrar ventana"
            visible: app.open
            onTriggered: app.tasksModel.requestClose(app.idx)
        }
    }
}
