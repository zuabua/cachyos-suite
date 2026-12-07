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
        "radiusSmall": 8,
        "radiusMedium": 12,
        "radiusLarge": 20,
        "spaceXs": 4,
        "spaceSm": 8,
        "spaceMd": 12,
        "spaceLg": 16,
        "spaceXl": 22,
        "barHeight": 34,
        "barMargin": 8,
        "windowTopInset": 40,
        "animationFast": 110,
        "animationNormal": 170,
        "surfaceAlpha": "0d",
        "raisedAlpha": "16",
        "frostedAlpha": "e0",
        "frostedStrongAlpha": "ea",
        "hoverAlpha": "1a",
        "borderAlpha": "24",
        "borderWidth": 1,
        "barIslandAlpha": "cc",
        "barAccentAlpha": "ff",
        "barIslandBorderWidth": 1,
        "fontFamily": "Adwaita Sans",
        "monoFamily": "FiraCode Nerd Font",
        "terminalFamily": "FiraCode Nerd Font Med",
        "fontScale": 100,
        "barFontScale": 112,
        "barTextOverride": "#182124",
        "bodyWeight": 400,
        "mediumWeight": 500,
        "strongWeight": 600,
        "headingWeight": 700
    })
    property var interfaceStyle: fallbackStyle

    // Material Design glyphs carried by every Nerd Font.
    readonly property string iconFamily: "FiraCode Nerd Font Propo"
    readonly property var iconCodes: ({
        "equal": 0xf01fc,
        "search": 0xf0349,
        "wifi": 0xf05a9,
        "wifiOff": 0xf05aa,
        "bluetooth": 0xf00af,
        "volume": 0xf057e,
        "volumeLow": 0xf057f,
        "volumeMid": 0xf0580,
        "mute": 0xf075f,
        "mic": 0xf036c,
        "micOff": 0xf036d,
        "brightness": 0xf00e0,
        "bell": 0xf009a,
        "bellOff": 0xf009b,
        "cog": 0xf0493,
        "power": 0xf0425,
        "lock": 0xf033e,
        "logout": 0xf0343,
        "focus": 0xf0594,
        "game": 0xf0297,
        "palette": 0xf03d8,
        "storage": 0xf0553,
        "home": 0xf02dc,
        "mouse": 0xf037d,
        "keyboard": 0xf030c,
        "monitor": 0xf0379,
        "apps": 0xf003b,
        "info": 0xf02fd,
        "cloud": 0xf0167,
        "play": 0xf040a,
        "pause": 0xf03e4,
        "previous": 0xf04ae,
        "next": 0xf04ad,
        "close": 0xf0156,
        "left": 0xf0141,
        "right": 0xf0142,
        "refresh": 0xf0450,
        "file": 0xf0224,
        "phone": 0xf011c,
        "music": 0xf075a,
        "text": 0xf09a8,
        "image": 0xf02e9,
        "ethernet": 0xf0200,
        "headphones": 0xf02cb,
        "plug": 0xf06a5,
        "battery": 0xf0079,
        "usb": 0xf0553,
        "pencil": 0xf03eb,
        "sunny": 0xf0599,
        "night": 0xf0594,
        "partlyCloudy": 0xf0595,
        "cloudy": 0xf0590,
        "fog": 0xf0591,
        "rainy": 0xf0597,
        "snowy": 0xf0598,
        "lightning": 0xf0593
    })

    function withAlpha(colorValue, alpha) {
        const value = String(colorValue || "");
        return value.match(/^#[0-9a-fA-F]{6}$/)
            ? "#" + alpha + value.substring(1)
            : value;
    }

    function paletteColor(role) {
        return String(root.palette[role] || root.fallbackPalette[role]);
    }

    function icon(name) {
        return String.fromCodePoint(root.iconCodes[name] || root.iconCodes.info);
    }

    // A new palette melts in over the old one, so the whole desktop changes
    // color together with the wallpaper instead of blinking.
    property var targetPalette: null
    property var meltFrom: ({})
    property real melt: 1
    property NumberAnimation meltAnimation: NumberAnimation {
        target: root
        property: "melt"
        from: 0
        to: 1
        duration: 800
        easing.type: Easing.InOutQuad
    }

    function mixHex(from, to, amount) {
        const pattern = /^#[0-9a-fA-F]{6}$/;
        if (!pattern.test(from) || !pattern.test(to))
            return to;
        let mixed = "#";
        for (let i = 1; i < 7; i += 2) {
            const start = parseInt(from.substring(i, i + 2), 16);
            const end = parseInt(to.substring(i, i + 2), 16);
            mixed += Math.round(start + (end - start) * amount).toString(16).padStart(2, "0");
        }
        return mixed;
    }

    onMeltChanged: {
        if (targetPalette === null)
            return;
        if (melt >= 1) {
            palette = targetPalette;
            return;
        }
        const blended = {};
        Object.keys(targetPalette).forEach(function(role) {
            blended[role] = root.mixHex(String(root.meltFrom[role] || ""),
                String(root.targetPalette[role]), root.melt);
        });
        palette = blended;
    }

    function usePalette(next) {
        if (targetPalette === null) {
            targetPalette = next;
            palette = next;
        } else if (JSON.stringify(next) !== JSON.stringify(targetPalette)) {
            meltFrom = palette;
            targetPalette = next;
            meltAnimation.restart();
        }
    }

    // A temporary accent (the playing song's cover) laid over the saved palette.
    property var filePalette: null
    property string tint: ""
    onTintChanged: applyTint()

    function applyTint() {
        if (filePalette !== null)
            root.usePalette(/^#[0-9a-fA-F]{6}$/.test(tint)
                ? Object.assign({}, filePalette, { "accent": tint }) : filePalette);
    }

    function loadPalette() {
        try {
            const value = JSON.parse(paletteFile.text() || "{}");
            if (value.palette && value.palette.background && value.palette.accent) {
                root.filePalette = value.palette;
                root.applyTint();
            }
        } catch (exception) {
            // A half-written file is followed by another change; keep what we have.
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

    function fontSize(baseSize) {
        // Nothing in the shell is set smaller than 11px.
        return Math.max(11, Math.round((Number(baseSize) + 1) * root.fontScale / 100));
    }

    function barFontSize(baseSize) {
        return Math.max(1, Math.round(Number(baseSize) * root.fontScale
            / 100 * root.barFontScale / 100));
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
    // Panels are tinted glass; everything inside one is a film of the text color,
    // so dark and light palettes both get correct contrast from the same rules.
    readonly property color glass: withAlpha(paletteColor("surface"), stringToken("frostedAlpha"))
    readonly property color surface: withAlpha(paletteColor("text"), stringToken("surfaceAlpha"))
    readonly property color surfaceRaised: withAlpha(paletteColor("text"), stringToken("raisedAlpha"))
    readonly property color surfaceFrosted: glass
    readonly property color surfaceFrostedStrong: withAlpha(paletteColor("surface"), stringToken("frostedStrongAlpha"))
    readonly property color surfaceHover: withAlpha(paletteColor("text"), stringToken("hoverAlpha"))
    readonly property color border: withAlpha(paletteColor("text"), stringToken("borderAlpha"))
    readonly property color barIslandSurface: withAlpha(paletteColor("background"), stringToken("barIslandAlpha"))
    readonly property color barAccent: withAlpha(paletteColor("accent"), stringToken("barAccentAlpha"))
    readonly property color scrim: "#4d000000"
    // Gap between the bar island and a popover that hangs from it.
    readonly property int popoverGap: 7

    readonly property color text: palette.text || fallbackPalette.text
    readonly property color textMuted: palette.textMuted || fallbackPalette.textMuted
    readonly property color barText: {
        const styleColor = String(interfaceStyle.barTextOverride || "");
        return styleColor.match(/^#[0-9a-fA-F]{6}$/)
            ? styleColor : palette.barText || textMuted;
    }
    readonly property color barLightText: "#f4f1ea"
    readonly property color accent: palette.accent || fallbackPalette.accent
    readonly property color accentSoft: withAlpha(palette.accent || fallbackPalette.accent, "2e")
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
