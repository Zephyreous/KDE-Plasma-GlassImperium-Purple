// Fondo de escritorio tal como lo ve el cristal: una imagen del mismo fondo animado, en la misma
// posición de pantalla. Cada ventana de la barra recorta su parte con (screenOffsetX, screenOffsetY).
// Es un fotograma fijo y no un video: el cristal de la píldora no necesita decodificar 30 fps en reposo.
import QtQuick
import QtQuick.Window

Item {
    id: backdrop

    // Posición de la esquina superior izquierda de esta ventana dentro de la pantalla.
    property real screenOffsetX: 0
    property real screenOffsetY: 0

    // Elemento que representa toda la pantalla; el cristal toma su textura por rectángulos.
    readonly property Item frame: screenFrame

    // No se dibuja en la ventana: solo es la fuente que leen las superficies de cristal.
    visible: false

    Item {
        id: screenFrame
        width: Screen.width
        height: Screen.height
        x: -backdrop.screenOffsetX
        y: -backdrop.screenOffsetY

        Rectangle { anchors.fill: parent; color: "#040607" }

        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("assets/backdrop_still.jpg")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }
    }
}
