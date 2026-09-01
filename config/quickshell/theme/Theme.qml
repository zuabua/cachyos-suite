pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property var fallbackPalette: ({
        "background": "#171416",
        "surface": "#2b2528",
        "surfaceRaised": "#3a3235",
        "surfaceHover": "#4a4042",
        "border": "#5f5150",
        "text": "#f3e9dc",
        "textMuted": "#b9aaa0",
        "accent": "#d08b68",
        "sage": "#9caf88",
        "danger": "#d47772",
        "warning": "#d6aa72",
        "blue": "#78a9c7",
        "purple": "#c08bb3",
        "cyan": "#66b1aa"
    })
    property var palette: fallbackPalette
    readonly property var fallbackStyle: ({
        "radiusSmall": 10,
        "radiusMedium": 16,
        "radiusLarge": 24,
        "spaceXs": 4,
        "spaceSm": 8,
        "spaceMd": 12,
        "spaceLg": 18,
        "spaceXl": 24,
        "barHeight": 34,
        "barMargin": 5,
        "windowTopInset": 0,
        "animationFast": 80,
        "animationNormal": 130,
        "surfaceAlpha": "c9",
        "raisedAlpha": "e2",
        "frostedAlpha": "a8",
        "frostedStrongAlpha": "d0",
        "hoverAlpha": "d3",
        "borderAlpha": "66",
        "borderWidth": 1,
        "barIslandAlpha": "c9",
        "barAccentAlpha": "ff",
        "barIslandBorderWidth": 1,
        "monochromeBar": false,
        "fontFamily": "Fira Sans",
        "monoFamily": "FiraCode Nerd Font",
        "terminalFamily": "FiraCode Nerd Font",
        "fontScale": 100,
        "barFontScale": 100,
        "barTextOverride": "",
        "bodyWeight": 400,
        "mediumWeight": 500,
        "strongWeight": 600,
        "headingWeight": 600
    })
    property var interfaceStyle: fallbackStyle

    function withAlpha(colorValue, alpha) {
        const value = String(colorValue || "");
        return value.match(/^#[0-9a-fA-F]{6}$/)
            ? "#" + alpha + value.substring(1)
            : value;
    }

    function loadPalette() {
        try {
            const value = JSON.parse(paletteFile.text() || "{}");
            if (value.palette && value.palette.background && value.palette.accent)
                root.palette = value.palette;
        } catch (exception) {
            root.palette = root.fallbackPalette;
        }
    }

    function loadStyle() {
        try {
            const value = JSON.parse(styleFile.text() || "{}");
            if (value.tokens && value.tokens.radiusMedium !== undefined)
                root.interfaceStyle = value.tokens;
        } catch (exception) {
            root.interfaceStyle = root.fallbackStyle;
        }
    }

    function numberToken(name) {
        const value = Number(root.interfaceStyle[name]);
        return isFinite(value) ? value : Number(root.fallbackStyle[name]);
    }

    function stringToken(name) {
        const value = String(root.interfaceStyle[name] || "");
        return value.length > 0 ? value : String(root.fallbackStyle[name]);
    }

    function booleanToken(name) {
        const value = root.interfaceStyle[name];
        return typeof value === "boolean" ? value : Boolean(root.fallbackStyle[name]);
    }

    function barStatusColor(colorValue) {
        return root.monochromeBar ? root.barText : colorValue;
    }

    function fontSize(baseSize) {
        return Math.max(1, Math.round(Number(baseSize) * root.fontScale / 100));
    }

    function barFontSize(baseSize) {
        return Math.max(1, Math.round(Number(baseSize) * root.fontScale
            / 100 * root.barFontScale / 100));
    }

    // Existing styles keep their authored geometry byte-for-byte. Still alone
    // substitutes the corresponding square-ish structural radius.
    function styledRadius(defaultRadius, stillRadius) {
        return root.monochromeBar ? stillRadius : defaultRadius;
    }

    property FileView paletteFile: FileView {
        path: {
            const configRoot = Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config";
            return configRoot + "/cozy/palette.json";
        }
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: root.loadPalette()
        onFileChanged: reload()
        onTextChanged: root.loadPalette()
    }

    property FileView styleFile: FileView {
        path: {
            const configRoot = Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config";
            return configRoot + "/cozy/style.json";
        }
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: root.loadStyle()
        onFileChanged: reload()
        onTextChanged: root.loadStyle()
    }

    readonly property color background: palette.background || fallbackPalette.background
    readonly property color surface: withAlpha(palette.surface || fallbackPalette.surface, stringToken("surfaceAlpha"))
    readonly property color surfaceRaised: withAlpha(palette.surfaceRaised || fallbackPalette.surfaceRaised, stringToken("raisedAlpha"))
    readonly property color surfaceFrosted: withAlpha(palette.surfaceRaised || fallbackPalette.surfaceRaised, stringToken("frostedAlpha"))
    readonly property color surfaceFrostedStrong: withAlpha(palette.surfaceRaised || fallbackPalette.surfaceRaised, stringToken("frostedStrongAlpha"))
    readonly property color surfaceHover: withAlpha(palette.surfaceHover || fallbackPalette.surfaceHover, stringToken("hoverAlpha"))
    readonly property color border: withAlpha(palette.border || fallbackPalette.border, stringToken("borderAlpha"))
    readonly property color barIslandSurface: withAlpha(palette.surface || fallbackPalette.surface, stringToken("barIslandAlpha"))
    readonly property color barAccent: monochromeBar
        ? withAlpha(root.barText, stringToken("barAccentAlpha"))
        : withAlpha(palette.accent || fallbackPalette.accent, stringToken("barAccentAlpha"))

    readonly property color text: palette.text || fallbackPalette.text
    readonly property color textMuted: palette.textMuted || fallbackPalette.textMuted
    readonly property color barText: {
        const styleColor = String(interfaceStyle.barTextOverride || "");
        return styleColor.match(/^#[0-9a-fA-F]{6}$/)
            ? styleColor : palette.barText || textMuted;
    }
    readonly property color barLightText: "#f4f1ea"
    readonly property color accent: palette.accent || fallbackPalette.accent
    readonly property color accentSoft: withAlpha(palette.accent || fallbackPalette.accent, "45")
    readonly property color accentBorder: withAlpha(palette.accent || fallbackPalette.accent, "88")
    readonly property color sage: palette.sage || fallbackPalette.sage
    readonly property color danger: palette.danger || fallbackPalette.danger
    readonly property color warning: palette.warning || fallbackPalette.warning
    readonly property color blue: palette.blue || fallbackPalette.blue
    readonly property color purple: palette.purple || fallbackPalette.purple
    readonly property color cyan: palette.cyan || fallbackPalette.cyan

    readonly property int radiusSmall: numberToken("radiusSmall")
    readonly property int radiusMedium: numberToken("radiusMedium")
    readonly property int radiusLarge: numberToken("radiusLarge")

    readonly property int spaceXs: numberToken("spaceXs")
    readonly property int spaceSm: numberToken("spaceSm")
    readonly property int spaceMd: numberToken("spaceMd")
    readonly property int spaceLg: numberToken("spaceLg")
    readonly property int spaceXl: numberToken("spaceXl")

    readonly property int barHeight: numberToken("barHeight")
    readonly property int barMargin: numberToken("barMargin")
    readonly property int windowTopInset: numberToken("windowTopInset")
    readonly property int animationFast: numberToken("animationFast")
    readonly property int animationNormal: numberToken("animationNormal")
    readonly property int borderWidth: numberToken("borderWidth")
    readonly property int barIslandBorderWidth: numberToken("barIslandBorderWidth")
    readonly property bool monochromeBar: booleanToken("monochromeBar")
    readonly property color barActiveText: monochromeBar ? barText : background

    readonly property string fontFamily: stringToken("fontFamily")
    readonly property string monoFamily: stringToken("monoFamily")
    readonly property string terminalFamily: stringToken("terminalFamily")
    readonly property int fontScale: numberToken("fontScale")
    readonly property int barFontScale: numberToken("barFontScale")
    readonly property int bodyWeight: numberToken("bodyWeight")
    readonly property int mediumWeight: numberToken("mediumWeight")
    readonly property int strongWeight: numberToken("strongWeight")
    readonly property int headingWeight: numberToken("headingWeight")
}
