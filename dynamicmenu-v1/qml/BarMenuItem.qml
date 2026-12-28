// Elemento de BarMenu con colores fijos de la marca (ver BarMenu.qml).
import QtQuick
import QtQuick.Controls as QQC2

QQC2.MenuItem {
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
