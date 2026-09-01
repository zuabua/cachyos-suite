import QtQuick
import "../theme"

Text {
    id: root

    property string tone: "neutral"

    visible: text.length > 0
    color: tone === "error" ? Theme.danger
        : tone === "warning" ? Theme.warning
        : tone === "success" ? Theme.sage
        : Theme.textMuted
    font.family: Theme.fontFamily
    font.weight: Theme.bodyWeight
    font.pixelSize: Theme.fontSize(9)
    wrapMode: Text.Wrap
}
