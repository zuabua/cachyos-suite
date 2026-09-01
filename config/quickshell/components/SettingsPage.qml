import QtQuick
import QtQuick.Controls
import "../theme"

Flickable {
    id: root

    default property alias contents: contentColumn.data

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: contentColumn.implicitHeight + Theme.spaceSm
    ScrollBar.vertical: ScrollBar {
        policy: ScrollBar.AsNeeded
        width: 5
    }

    Column {
        id: contentColumn
        width: root.width - 10
        spacing: Theme.spaceMd
    }
}
