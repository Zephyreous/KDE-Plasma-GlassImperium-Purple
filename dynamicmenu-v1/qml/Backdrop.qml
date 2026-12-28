// Fondo de escritorio tal como lo ve el cristal: el mismo video del fondo, en la misma posición de pantalla.
// Cada ventana de la barra o del lanzador recorta su parte con (screenOffsetX, screenOffsetY).
import QtQuick
import QtQuick.Window
import QtMultimedia

Item {
    id: backdrop

    // Posición de la esquina superior izquierda de esta ventana dentro de la pantalla.
    property real screenOffsetX: 0
    property real screenOffsetY: 0
    // Pausa el video cuando la ventana no se ve (ahorra CPU).
    property bool running: true

    // Elemento que representa toda la pantalla; el cristal toma su textura por rectángulos.
    readonly property Item frame: screenFrame

    // No se dibuja en la ventana: solo es la fuente que leen las superficies de cristal.
    visible: false

    onRunningChanged: running ? player.play() : player.pause()
    Component.onCompleted: running ? player.play() : player.pause()

    Item {
        id: screenFrame
        width: Screen.width
        height: Screen.height
        x: -backdrop.screenOffsetX
        y: -backdrop.screenOffsetY

        Rectangle { anchors.fill: parent; color: "#040607" }

        VideoOutput {
            id: video
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
        }

        MediaPlayer {
            id: player
            source: Qt.resolvedUrl("assets/ribbon_loop.webm")
            videoOutput: video
            loops: MediaPlayer.Infinite
            autoPlay: true
        }

    }
}
