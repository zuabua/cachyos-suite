import QtQuick
import "../theme"

Text {
    color: Theme.textMuted
    font.family: Theme.fontFamily
    font.weight: Theme.bodyWeight
    font.pixelSize: Theme.fontSize(10)
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.Wrap
    lineHeight: 1.35
}
