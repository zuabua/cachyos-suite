import QtQuick
import "../theme"

Rectangle {
    id: root

    required property string symbol
    required property string title
    required property string detail
    property bool active: false
    property bool available: true
    property bool showDetails: false
    property color highlightColor: Theme.accent

    signal toggled()
    signal detailsRequested()

    width: 131
    height: 66
    radius: Theme.radiusMedium
    color: active ? Theme.withAlpha(highlightColor, "45") : Theme.surface
    border.width: Theme.borderWidth
    border.color: activeFocus ? Theme.accentBorder
        : active ? Theme.withAlpha(highlightColor, "88") : Theme.border
    opacity: available ? 1 : 0.5
    activeFocusOnTab: available

    Accessible.role: Accessible.Button
    Accessible.name: root.title
    Accessible.description: root.detail + (root.showDetails
        ? ". Press Right Arrow for details." : "")
    Accessible.onPressAction: if (root.available) root.toggled()

    Rectangle {
        id: iconSurface
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: Theme.styledRadius(12, Theme.radiusMedium)
        color: root.active ? root.highlightColor : Theme.withAlpha(root.highlightColor, "2b")

        Text {
            anchors.centerIn: parent
            text: root.symbol
            color: root.active ? Theme.background : root.highlightColor
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(13)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: iconSurface.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: parent.right
        anchors.rightMargin: root.showDetails ? 24 : Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.detail
            color: root.active ? root.highlightColor : Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showDetails
        text: "›"
        color: detailsHover.hovered ? Theme.text : Theme.textMuted
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(20)

        HoverHandler { id: detailsHover }
        TapHandler {
            enabled: root.available
            onTapped: root.detailsRequested()
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: root.available
        onTapped: function(eventPoint) {
            if (!root.showDetails || eventPoint.position.x < root.width - 30)
                root.toggled();
        }
    }
    Keys.onPressed: function(event) {
        if (!root.available)
            return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
            root.toggled();
            event.accepted = true;
        } else if (event.key === Qt.Key_Right && root.showDetails) {
            root.detailsRequested();
            event.accepted = true;
        }
    }
}
