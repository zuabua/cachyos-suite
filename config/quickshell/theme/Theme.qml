pragma Singleton

import QtQuick

QtObject {
    readonly property color background: "#171416"
    readonly property color surface: "#c92b2528"
    readonly property color surfaceRaised: "#e23a3235"
    readonly property color surfaceHover: "#d34a4042"
    readonly property color border: "#665f5150"

    readonly property color text: "#f3e9dc"
    readonly property color textMuted: "#b9aaa0"
    readonly property color accent: "#d08b68"
    readonly property color accentSoft: "#45d08b68"
    readonly property color accentBorder: "#88d08b68"
    readonly property color sage: "#9caf88"
    readonly property color danger: "#d47772"

    readonly property int radiusSmall: 10
    readonly property int radiusMedium: 16
    readonly property int radiusLarge: 24

    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 18
    readonly property int spaceXl: 24

    readonly property int barHeight: 38
    readonly property int barMargin: 6
    readonly property int animationFast: 120
    readonly property int animationNormal: 190

    readonly property string fontFamily: "Fira Sans"
    readonly property string monoFamily: "FiraCode Nerd Font"
}
