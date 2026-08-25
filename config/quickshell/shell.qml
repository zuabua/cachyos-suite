//@ pragma ShellId cozy-desktop

import QtQuick
import Quickshell
import "components"

ShellRoot {
    Variants {
        model: Quickshell.screens

        Wallpaper {}
    }

    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
