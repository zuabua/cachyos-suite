import QtQuick
import QtQuick.Controls
import "../theme"

ListView {
    property int scrollbarWidth: 5

    spacing: Theme.spaceXs
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    ScrollBar.vertical: ScrollBar {
        policy: ScrollBar.AsNeeded
        width: parent.scrollbarWidth
    }
}
