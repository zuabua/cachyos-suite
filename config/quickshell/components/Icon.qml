import QtQuick
import "../theme"

Text {
    property string name: ""
    property int size: 15

    text: Theme.icon(name)
    color: Theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    font.family: Theme.iconFamily
    font.pixelSize: Theme.fontSize(size)
}
