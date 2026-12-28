// Menú de la barra con colores fijos de la marca. No depende del estilo ni de la paleta del sistema,
// que en esta ventana no llegan a los elementos (salían negros sin texto).
import QtQuick
import QtQuick.Controls as QQC2

QQC2.Menu {
    id: menu
    // Se dibuja dentro de la ventana de la barra (no como ventana aparte).
    popupType: QQC2.Popup.Item
    padding: 6

    background: Rectangle {
        color: "#2A1830"
        radius: 12
        border.color: "#5B2A62"
        border.width: 1
    }

    delegate: QQC2.MenuItem {
        id: item
        implicitWidth: 220
        implicitHeight: 34
        contentItem: Text {
            text: item.text
            color: item.enabled ? (item.highlighted ? "#FFFFFF" : "#E3D9FC") : "#7D7394"
            font.pixelSize: 14
            verticalAlignment: Text.AlignVCenter
            leftPadding: 12
            rightPadding: 12
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: 8
            color: item.highlighted ? "#4928C2" : "transparent"
        }
    }
}
