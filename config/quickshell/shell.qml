//@ pragma ShellId cozy-desktop

import QtQuick
import Quickshell
import "components"

ShellRoot {
    Variants {
        variants: Quickshell.screens

        Bar {}
    }
}
