pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services

Scope {
    FontLoader {
        id: islandFont
        source: Quickshell.env("CAELESTIA_ISLAND_FONT")
    }
    Controller {
        id: islandController
    }
    Binding {
        target: IslandBridge
        property: "controller"
        value: islandController
    }
    Variants {
        model: Screens.screens
        Scope {
            required property ShellScreen modelData
            MenuBar {
                id: menuBar
                popup: islandWindow
                screen: modelData
                controller: islandController
            }
            IslandWindow {
                id: islandWindow
                screen: modelData
                controller: islandController
                menuBar: menuBar
                targetScreenName: modelData.name
            }
            LyricsWindow {
                targetScreenName: modelData.name
                screen: modelData
                controller: islandController
            }
            LauncherWindow {
                screen: modelData
            }
        }
    }
}
