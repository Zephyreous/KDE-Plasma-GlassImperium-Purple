// Fondo animado: cinta de cristal líquido en bucle sin costuras (ribbon_loop.webm).
// El video se renderiza offline y se reproduce en bucle; consume poca GPU y CPU.
import QtQuick
import QtMultimedia
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    Rectangle {
        anchors.fill: parent
        color: "#040607"

        VideoOutput {
            id: output
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
        }

        MediaPlayer {
            id: player
            source: Qt.resolvedUrl("ribbon_loop.webm")
            videoOutput: output
            loops: MediaPlayer.Infinite
            audioOutput: null
            Component.onCompleted: play()
        }
    }
}
