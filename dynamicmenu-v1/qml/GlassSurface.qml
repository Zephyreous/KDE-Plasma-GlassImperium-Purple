// Superficie de cristal: toma el fondo del escritorio (Backdrop), lo refracta en los bordes,
// lo desenfoca un poco en el centro y le pone tinte y borde de luz. El contenido va encima.
import QtQuick

Item {
    id: glass

    // Backdrop de la ventana donde vive esta superficie.
    property Item backdrop: null
    property real cornerRadius: 24
    property real edgeDepth: 28
    property real refraction: 16
    property real blurMix: 0.45
    property color tintColor: "#2A1830"
    property real tintStrength: 0.25
    property real rimWidth: 1.4
    // 1 = muestra el fondo de escritorio (Backdrop); 0 = el fondo lo pone KWin detrás de la ventana.
    property real sampleBackdrop: 1.0
    // Cobertura total en modo sin muestreo (0..1). El resto deja ver el desenfoque de KWin.
    property real coverage: 1.0

    default property alias content: holder.data

    // Región de la pantalla que cubre esta superficie.
    property rect srcRect: Qt.rect(0, 0, 1, 1)

    function updateRect() {
        if (!backdrop || !backdrop.frame) return
        var p = glass.mapToItem(backdrop.frame, 0, 0)
        glass.srcRect = Qt.rect(p.x, p.y, glass.width, glass.height)
    }
    onXChanged: updateRect()
    onYChanged: updateRect()
    onWidthChanged: updateRect()
    onHeightChanged: updateRect()
    onBackdropChanged: updateRect()
    Component.onCompleted: updateRect()

    ShaderEffectSource {
        id: tex
        width: glass.width
        height: glass.height
        sourceItem: glass.backdrop ? glass.backdrop.frame : null
        sourceRect: glass.srcRect
        live: true
        hideSource: false
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        property variant src: tex
        property vector2d size: Qt.vector2d(glass.width, glass.height)
        property real radius: glass.cornerRadius
        property real edgeDepth: glass.edgeDepth
        property real refraction: glass.refraction
        property real blurMix: glass.blurMix
        property vector4d tint: Qt.vector4d(glass.tintColor.r, glass.tintColor.g, glass.tintColor.b, glass.tintStrength)
        property real rimWidth: glass.rimWidth
        property real sampleBackdrop: glass.sampleBackdrop
        property real coverage: glass.coverage
        fragmentShader: Qt.resolvedUrl("shaders/glass.frag.qsb")
    }

    Item {
        id: holder
        anchors.fill: parent
    }
}
