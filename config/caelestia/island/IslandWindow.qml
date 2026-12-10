pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

PanelWindow {
    id: root
    required property var controller
    required property PanelWindow menuBar
    required property string targetScreenName
    readonly property var monitor: Brightness.getMonitorForScreen(screen)
    readonly property var screenState: ShellState.forScreen(screen)
    readonly property bool hasPage: controller.page !== "idle"
    readonly property string focusedScreen: Hypr.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""
    readonly property string displayScreen: (hasPage ? controller.pageScreen : "") || focusedScreen
    readonly property bool expanded: targetScreenName === displayScreen && controller.mode !== "idle"
        && (controller.mode !== "media" || hasPage || (!!Players.active?.trackTitle && Players.active.isPlaying))

    property string shownMode: "idle"
    Binding on shownMode {
        when: root.expanded
        value: root.controller.mode === "media" && !root.hasPage ? "nowPlaying" : root.controller.mode
        restoreMode: Binding.RestoreNone
    }
    readonly property bool banner: shownMode === "notification" || shownMode === "nowPlaying"
    readonly property bool rightAligned: banner || ["controls", "notifications", "system", "volume", "brightness", "network", "microphone"].includes(shownMode)

    readonly property bool joined: expanded && hasPage
    readonly property real joinedX: rightAligned ? screen.width - Tokens.barInset - implicitWidth : Math.round((screen.width - implicitWidth) / 2)

    visible: expanded
    color: "transparent"
    anchors.top: true
    anchors.right: rightAligned
    margins.top: joined ? Tokens.barEdge : Tokens.barBottom
    margins.right: rightAligned ? Tokens.barInset : 0
    implicitWidth: Math.min(screen.width - 2 * Tokens.barInset, banner ? 448 : shownMode === "controls" ? 344 : Tokens.expandedWidth)
    implicitHeight: surface.height + 24
    WlrLayershell.namespace: "caelestia-island"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: root.expanded && root.hasPage ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region {
        item: root.expanded ? surface : null
        radius: root.joined ? 0 : surface.radius
    }
    HyprlandFocusGrab {
        active: root.expanded && root.hasPage
        windows: [root, root.menuBar]
        onCleared: {
            const page = root.controller.page;
            Qt.callLater(() => {
                if (root.expanded && root.controller.page === page)
                    root.controller.dismiss();
            });
        }
    }
    Connections {
        target: root.monitor
        function onBrightnessChanged() {
            if (root.targetScreenName === root.focusedScreen)
                root.controller.pulse("brightness");
        }
    }
    Connections {
        target: root.screenState
        function onDashboardChanged() {
            if (root.screenState.dashboard) {
                root.controller.open("overview", root.targetScreenName);
                root.screenState.dashboard = false;
            }
        }
        function onUtilitiesChanged() {
            if (root.screenState.utilities) {
                root.controller.open("controls", root.targetScreenName);
                root.screenState.utilities = false;
            }
        }
        function onSessionChanged() {
            if (root.screenState.session) {
                root.controller.open("system", root.targetScreenName);
                root.screenState.session = false;
            }
        }
    }

    PanelFrame {
        id: surface
        readonly property int inset: root.banner ? 9 : 12
        attached: root.joined
        y: attached ? 0 : 6
        width: root.width
        height: Math.min(root.screen.height - Tokens.barBottom - 32, Math.ceil(contentLoader.implicitHeight + 2 * inset))
        radius: root.banner ? 14 : Tokens.panelRadius

        Flickable {
            anchors.fill: parent
            anchors.margins: surface.inset
            clip: true
            contentHeight: contentLoader.implicitHeight
            interactive: contentHeight > height

            Loader {
                id: contentLoader
                width: parent.width
                active: root.expanded
                onLoaded: enter.restart()

                NumberAnimation {
                    id: enter
                    target: contentLoader
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Tokens.fast
                    easing.type: Tokens.easing
                }
                sourceComponent: root.shownMode === "idle" ? null : root.banner ? bannerContent : fullContent
            }
        }

        focus: root.expanded
        Keys.onEscapePressed: root.controller.dismiss()
    }

    Component {
        id: bannerContent
        CompactBanner {
            mode: root.shownMode
            notification: root.controller.popup
            onDismissed: root.controller.dismiss()
            onOpened: {
                const page = root.shownMode === "notification" ? "notifications" : "media";
                root.controller.dismiss();
                root.controller.open(page, root.targetScreenName);
            }
        }
    }

    Component {
        id: fullContent
        IslandContent {
            mode: root.shownMode
            controller: root.controller
            screenName: root.targetScreenName
            monitor: root.monitor
        }
    }
}
