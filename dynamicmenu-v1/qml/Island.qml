// SPDX-License-Identifier: GPL-2.0-or-later
// Píldora de la barra: apps (abiertas al contraer, todas al expandir), bandeja, hora y batería.
// Se expande con el cursor encima. Un clic en el hueco (no en una app) abre el menú.
import QtQuick
import "Timing.js" as Timing
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import Qt.labs.settings
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.glassimperium.tray

Item {
    id: pill

    signal menuRequested()

    // Ajustes propios del proceso (sustituyen a Plasmoid.configuration).
    Settings {
        id: settings
        category: "dynamicmenu"
        property var launchers: ["applications:org.kde.discover.desktop", "applications:org.kde.dolphin.desktop", "applications:org.kde.kwrite.desktop", "applications:systemsettings.desktop", "applications:org.mozilla.firefox.desktop"]
    }

    // Un menú abierto (de app o de bandeja) mantiene la píldora expandida mientras se usa.
    property bool holdOpen: false
    // Fondo del escritorio para el cristal (lo pone Main).
    property var backdrop: null
    readonly property bool expanded: hover.containsMouse || holdOpen || calendarOpen

    // Modo ventana completa: si la app activa está en pantalla completa o maximizada, la píldora se esconde y deja un brillo.
    readonly property bool autoHide: fsCount > 0
    property int fsCount: 0
    // Puntero cerca: sobre la píldora o en la franja inferior de la pantalla (la marca Main.qml).
    property bool stripNear: false
    readonly property bool pointerNear: hover.containsMouse || stripNear
    // Se mantiene visible mientras el puntero está cerca, y un poco más al salir.
    property bool autoShown: false
    // Abierto desde el lanzador: no se esconde.
    property bool keepOpen: false
    readonly property bool revealed: !autoHide || autoShown || holdOpen || calendarOpen || keepOpen
    readonly property real hiddenOffset: height + 40

    onPointerNearChanged: {
        if (pointerNear) {
            hideTimer.stop();
            autoShown = true;
        } else {
            hideTimer.restart();
        }
    }
    Timer {
        id: hideTimer
        interval: 700
        onTriggered: pill.autoShown = false
    }

    // Cuenta las apps en pantalla completa (sin minimizar).
    function recountFullscreen() {
        let n = 0;
        for (let i = 0; i < fsProbe.count; i++) {
            const d = fsProbe.itemAt(i);
            if (d && d.isFull && !d.isMin)
                n++;
        }
        fsCount = n;
    }
    Repeater {
        id: fsProbe
        model: tasks
        delegate: Item {
            // Los roles del modelo llevan mayúscula: se leen con model.<rol>.
            // Cuenta si la app activa está en pantalla completa o maximizada (no las del fondo).
            readonly property bool isFull: (model.IsFullScreen === true || model.IsMaximized === true) && model.IsActive === true
            readonly property bool isMin: model.IsMinimized === true
            visible: false
            onIsFullChanged: pill.recountFullscreen()
            onIsMinChanged: pill.recountFullscreen()
            Component.onCompleted: pill.recountFullscreen()
        }
        onItemRemoved: pill.recountFullscreen()
    }
    property real pointerX: -1
    // Tamaño fijo de los iconos; solo crecen con el efecto magnético del hover.
    readonly property real iconSize: Kirigami.Units.iconSizes.large

    // La píldora ocupa el alto del panel y su ancho sigue al contenido.
    Layout.fillHeight: true
    Layout.preferredHeight: Kirigami.Units.iconSizes.huge
    Layout.minimumHeight: Kirigami.Units.iconSizes.medium
    implicitHeight: Kirigami.Units.iconSizes.huge
    // Mientras la píldora se expande, reserva el ancho de las apps que van a aparecer (la píldora crece primero).
    property real pendingWidth: 0
    // Espacio reservado para las apps cerradas: se descuenta a medida que cada app ocupa su lugar,
    // así el ancho total no cambia al revelarlas (antes se encogía de golpe).
    readonly property real pendingTerm: pill.expanded ? Math.max(0, pill.pendingWidth - pill.revealedSlots()) : 0
    function revealedSlots() {
        let w = 0;
        for (let i = 0; i < row.children.length; i++) {
            const c = row.children[i];
            if (c.launcherUrl !== undefined && c.isPinned && !c.open)
                w += c.slotWidth;
        }
        return w;
    }
    Layout.preferredWidth: Math.max(Kirigami.Units.gridUnit * 14, row.implicitWidth + Kirigami.Units.gridUnit * 2.5 + pill.pendingTerm)
    // Ancho que necesita la barra; la ventana independiente lo usa para dimensionarse.
    implicitWidth: Math.max(Kirigami.Units.gridUnit * 14, row.implicitWidth + Kirigami.Units.gridUnit * 2.5 + pill.pendingTerm)
    width: implicitWidth
    // Duración única para expandir y contraer: el ancho se anima (antes saltaba de golpe).
    Behavior on width { NumberAnimation { duration: Timing.pillWidthMs; easing.type: Easing.OutCubic } }

    // Desliza la píldora hacia abajo (fuera de la pantalla) y de vuelta.
    transform: Translate {
        y: pill.revealed ? 0 : pill.hiddenOffset
        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
    }

    // Anclados: se guardan en la configuración del applet.
    // La configuración puede llegar como lista o como texto separado por comas: se normaliza a lista.
    function toList(v) {
        if (!v) return [];
        if (typeof v === "string") return v.split(",").filter(s => s.length > 0);
        return Array.from(v);
    }
    readonly property var pinned: toList(settings.launchers)

    TaskManager.TasksModel {
        id: tasks
        separateLaunchers: false
        // Orden manual: las apps siguen el orden de las anclas guardado (no el orden de apertura).
        sortMode: TaskManager.TasksModel.SortManual
        groupMode: TaskManager.TasksModel.GroupDisabled
        launcherList: pill.pinned

        // Igual que la barra original: el modelo es la fuente de verdad del orden y lo guarda.
        onLauncherListChanged: settings.launchers = launcherList
    }

    // Bordes horizontales de las apps visibles, en coordenadas de la fila (para limitar el arrastre).
    function appBounds() {
        let left = Infinity, right = -Infinity;
        for (let i = 0; i < row.children.length; i++) {
            const c = row.children[i];
            if (c.launcherUrl !== undefined && c.visible) {
                left = Math.min(left, c.x);
                right = Math.max(right, c.x + c.width);
            }
        }
        return left === Infinity ? null : { left: left, right: right };
    }

    // Verdadero durante un reordenado: las apps se deslizan en lugar de saltar.
    property bool reordering: false
    Timer {
        id: reorderDone
        interval: Timing.reorderLockMs
        onTriggered: pill.reordering = false
    }

    // Reordena en vivo: cuando el centro de la app arrastrada cruza el centro de su vecina, se intercambian.
    function reorderTo(url, centerX) {
        if (pill.reordering)
            return;
        const items = [];
        for (let i = 0; i < row.children.length; i++) {
            const c = row.children[i];
            if (c.launcherUrl !== undefined && c.isPinned && c.visible)
                items.push(c);
        }
        items.sort((u, v) => u.x - v.x);
        const i = items.findIndex(c => c.launcherUrl === url);
        if (i < 0)
            return;
        const left = items[i - 1];
        const right = items[i + 1];
        let target = null;
        if (right && centerX > right.x + right.width / 2)
            target = right;
        else if (left && centerX < left.x + left.width / 2)
            target = left;
        if (!target)
            return;
        pill.reordering = true;
        reorderDone.restart();
        tasks.move(items[i].row, target.row);
    }

    function togglePin(url) {
        const list = pill.pinned.slice();
        const i = list.indexOf(url);
        if (i >= 0)
            list.splice(i, 1);
        else
            list.push(url);
        settings.launchers = list;
        tasks.launcherList = list;
    }

    // Altura visual de la píldora: centrada en el panel, independiente de la altura que asigna el layout.
    GlassSurface {
        id: pillGlass
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Kirigami.Units.iconSizes.huge
        backdrop: pill.backdrop
        cornerRadius: height / 2
        edgeDepth: 22
        refraction: 14
        blurMix: 0.4
        tintColor: "#5B2A62"
        tintStrength: 0.22
        rimWidth: 1.2
    }

    // Hover y clic en el hueco. Va detrás de las apps: estas reciben sus propios clics.
    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onClicked: pill.menuRequested()
        onPositionChanged: mouse => {
            const p = mapToItem(row, mouse.x, mouse.y);
            pill.pointerX = p.x;
        }
        onExited: pill.pointerX = -1
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: tasks
            delegate: AppButton {
                required property int index
                row: index
                tasksModel: tasks
                expanded: pill.appsRevealed
                iconSize: pill.iconSize
                pointerX: pill.pointerX
                pinned: pill.pinned
                onPinToggled: url => pill.togglePin(url)
                onMoveRequested: (url, centerX) => pill.reorderTo(url, centerX)
                onMenuOpenChanged: open => pill.holdOpen = open
                pillItem: pill
            }
        }

        // Bandeja del sistema: un solo botón; al pulsarlo se despliegan todos los elementos.
        Item {
            id: trayButton
            Layout.preferredWidth: pill.iconSize
            Layout.fillHeight: true

            Kirigami.Icon {
                anchors.centerIn: parent
                width: pill.iconSize - 6
                height: width
                source: "go-up"
                color: "#E3D9FC"
                isMask: true
            }
            MouseArea {
                anchors.fill: parent
                onClicked: trayMenu.popup(trayButton, 0, -trayMenu.height - Kirigami.Units.smallSpacing)
            }
        }

        BarMenu {
            id: trayMenu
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
            onAboutToShow: pill.holdOpen = true
            onClosed: pill.holdOpen = false

            BarMenuItem {
                enabled: false
                visible: TrayBridge.items.length === 0
                text: "Sin elementos de bandeja"
            }

            Repeater {
                model: TrayBridge.items
                delegate: BarMenuItem {
                    required property var modelData
                    text: modelData.title || modelData.iconName
                    icon.name: modelData.iconName
                    onTriggered: TrayBridge.activate(modelData.service, modelData.path, 0, 0)
                }
            }
        }

        // Hora y batería: siempre visibles.
        // Hora y fecha (día/mes) debajo. Un clic abre el calendario.
        ColumnLayout {
            id: clockBox
            spacing: 0
            Layout.alignment: Qt.AlignVCenter
            Text {
                id: clock
                Layout.alignment: Qt.AlignHCenter
                text: pill.timeText
                color: "#E3D9FC"
                font.pixelSize: Kirigami.Units.gridUnit * 0.95
                font.bold: true
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: pill.dateText
                color: "#E3D9FC"
                opacity: 0.7
                font.pixelSize: Kirigami.Units.gridUnit * 0.6
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    pill.clockCenter = clockBox.mapToItem(null, clockBox.width / 2, 0).x;
                    pill.calendarOpen = !pill.calendarOpen;
                }
            }
        }

        // Estado del sistema: aparece con la píldora expandida, con la misma animación que las apps.
        RowLayout {
            id: statusRow
            spacing: Kirigami.Units.smallSpacing
            opacity: pill.showStatus ? 1 : 0
            Layout.preferredWidth: pill.showStatus ? implicitWidth : 0
            Behavior on opacity { NumberAnimation { duration: Timing.statusFadeMs; easing.type: Easing.OutCubic } }
            Behavior on Layout.preferredWidth { NumberAnimation { duration: Timing.pillWidthMs; easing.type: Easing.OutCubic } }
            clip: true

            // Espacio entre la hora y los iconos de sistema.
            Item {
                Layout.preferredWidth: Kirigami.Units.largeSpacing
                Layout.preferredHeight: 1
            }
            Kirigami.Icon { source: pill.wifiIcon; color: "#E3D9FC"; isMask: true; Layout.preferredWidth: pill.iconSize; Layout.preferredHeight: pill.iconSize; MouseArea { anchors.fill: parent; onClicked: pill.openSettings("kcm_networkmanagement") } }
            Kirigami.Icon { source: pill.volumeIcon; color: "#E3D9FC"; isMask: true; Layout.preferredWidth: pill.iconSize; Layout.preferredHeight: pill.iconSize; MouseArea { anchors.fill: parent; onClicked: pill.openSettings("kcm_pulseaudio") } }
            Kirigami.Icon { source: pill.bluetoothIcon; color: "#E3D9FC"; isMask: true; Layout.preferredWidth: pill.iconSize; Layout.preferredHeight: pill.iconSize; MouseArea { anchors.fill: parent; onClicked: pill.openSettings("kcm_bluetooth") } }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                source: pill.batteryIcon
                color: "#E3D9FC"
                isMask: true
                MouseArea { anchors.fill: parent; onClicked: pill.openSettings("kcm_powerdevilprofilesconfig") }
                Layout.preferredWidth: pill.iconSize
                Layout.preferredHeight: pill.iconSize
            }
            Text {
                text: pill.batteryText
                color: "#E3D9FC"
                font.pixelSize: Kirigami.Units.gridUnit * 0.9
            }
        }
    }

    // Hora y batería.
    property string timeText: ""
    property string dateText: ""
    property bool calendarOpen: false
    // Centro horizontal de la hora en la pantalla: el calendario se alinea con ella.
    property real clockCenter: 0
    property var calendarCells: []
    property string calendarTitle: ""
    property int calendarToday: 0
    onCalendarOpenChanged: if (calendarOpen) refreshCalendar()

    // Cierra menús y calendario (cuando otra ventana toma el foco).
    function closeMenus() {
        trayMenu.close();
        calendarOpen = false;
    }

    function refreshCalendar() {
        const now = new Date();
        const y = now.getFullYear(), m = now.getMonth();
        const first = (new Date(y, m, 1).getDay() + 6) % 7;   // semana desde lunes
        const days = new Date(y, m + 1, 0).getDate();
        let cells = [];
        for (let i = 0; i < first; i++) cells.push(0);
        for (let d = 1; d <= days; d++) cells.push(d);
        while (cells.length % 7 !== 0) cells.push(0);
        calendarCells = cells;
        calendarTitle = Qt.formatDate(now, "MMMM yyyy");
        calendarToday = now.getDate();
    }
    property string batteryText: ""
    property string batteryIcon: "battery-good"
    property int tick: 0

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            pill.timeText = Qt.formatTime(new Date(), "HH:mm");
            pill.dateText = Qt.formatDate(new Date(), "dd/MM");
            // Lectura de batería solo cada minuto: evita lanzar comandos en bucle en reposo.
            if (pill.expanded && pill.tick % 15 === 0)
                statusSource.connectSource(pill.statusCommand);
            if (pill.tick % 60 === 0)
                batterySource.connectSource("cat /sys/class/power_supply/BAT0/capacity /sys/class/power_supply/BAT0/status");
            pill.tick++;
        }
    }

    // Abre el módulo de configuración de Plasma correspondiente (Wi-Fi, volumen, Bluetooth, energía).
    function openSettings(kcm) {
        settingsSource.connectSource("nohup kcmshell6 " + kcm + " >/dev/null 2>&1 &");
    }
    P5Support.DataSource {
        id: settingsSource
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    // Wi-Fi, volumen y Bluetooth: solo se leen mientras la píldora está expandida.
    property string wifiIcon: "network-wireless-signal-excellent"
    property string volumeIcon: "audio-volume-medium"
    property string bluetoothIcon: "network-bluetooth-activated-symbolic"
    readonly property string statusCommand: "nmcli -t -f WIFI g; pactl get-sink-mute @DEFAULT_SINK@; pactl get-sink-volume @DEFAULT_SINK@; bluetoothctl show"
    // Apps: la píldora se expande primero y luego aparecen las anclas.
    property bool appsRevealed: false
    onExpandedChanged: {
        if (expanded) {
            // Ancho que ocuparán las anclas que están cerradas (reservado desde el inicio).
            let w = 0;
            for (let i = 0; i < row.children.length; i++) {
                const c = row.children[i];
                if (c.launcherUrl !== undefined && c.isPinned && !c.open)
                    w += c.fullSlot;
            }
            pill.pendingWidth = w;
            statusSource.connectSource(pill.statusCommand);
            appsReveal.restart();
            statusReveal.restart();
        } else {
            appsReveal.stop();
            statusReveal.stop();
            pill.appsRevealed = false;
            pill.showStatus = false;
        }
    }
    Timer {
        id: appsReveal
        interval: Timing.appsRevealDelayMs
        onTriggered: pill.appsRevealed = true
    }
    // Los iconos de sistema se revelan después de que la píldora empieza a expandirse.
    property bool showStatus: false
    Timer {
        id: statusReveal
        interval: Timing.statusRevealDelayMs
        onTriggered: pill.showStatus = true
    }

    P5Support.DataSource {
        id: statusSource
        engine: "executable"
        onNewData: (source, data) => {
            const out = String(data["stdout"] || "");
            const wifi = /^enabled/m.test(out) || out.indexOf("enabled") === 0;
            pill.wifiIcon = wifi ? "network-wireless-signal-excellent" : "network-wireless-disconnected";
            const muted = /Mute:\s*yes/.test(out);
            const vol = /(\d+)%/.exec(out);
            const level = vol ? parseInt(vol[1]) : 0;
            pill.volumeIcon = muted ? "audio-volume-muted" : level >= 66 ? "audio-volume-high" : level >= 33 ? "audio-volume-medium" : "audio-volume-low";
            const bt = /Powered:\s*yes/.test(out);
            pill.bluetoothIcon = bt ? "network-bluetooth-activated-symbolic" : "network-bluetooth-inactive-symbolic";
            disconnectSource(source);
        }
    }

    P5Support.DataSource {
        id: batterySource
        engine: "executable"
        onNewData: (source, data) => {
            const lines = String(data["stdout"] || "").trim().split("\n");
            const level = parseInt(lines[0]);
            const st = (lines[1] || "").trim();
            const charging = st === "Charging" || st === "Full";
            if (!isNaN(level)) {
                pill.batteryText = level + "%";
                const base = level >= 80 ? "battery-full" : level >= 50 ? "battery-good" : level >= 20 ? "battery-low" : "battery-caution";
                pill.batteryIcon = charging ? base + "-charging" : base;
            }
            disconnectSource(source);
        }
    }
}
