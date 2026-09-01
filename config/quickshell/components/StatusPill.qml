import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    property string accessibleName: ""
    property string tooltip: ""
    property bool interactive: true
    property color barTextColor: Theme.barText
    readonly property bool hovered: pillHover.hovered
    signal activated()

    function barStatusColor(colorValue) {
        return Theme.monochromeBar ? root.barTextColor : colorValue;
    }

    implicitWidth: 28
    implicitHeight: 28
    radius: Theme.styledRadius(Math.round(height / 2), Theme.radiusSmall)
    color: hovered ? Theme.surfaceHover : "transparent"
    border.width: activeFocus ? 2 : 0
    border.color: Theme.accentBorder
    opacity: interactive ? 1 : 0.45
    activeFocusOnTab: interactive

    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.description: tooltip
    Accessible.onPressAction: if (root.interactive) root.activated()

    HoverHandler { id: pillHover }
    TapHandler {
        enabled: root.interactive
        onTapped: root.activated()
    }
    Keys.onPressed: function(event) {
        if (root.interactive && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space)) {
            root.activated();
            event.accepted = true;
        }
    }
}
