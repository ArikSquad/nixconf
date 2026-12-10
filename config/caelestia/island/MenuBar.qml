pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.State
import qs.services
import qs.utils

PanelWindow {
    id: root
    property bool expanded: false
    required property var controller
    required property IslandWindow popup
    readonly property real seamX: expanded ? appMenu.x : popup.joined ? popup.joinedX : 0
    readonly property real seamWidth: expanded ? appMenu.width : popup.joined ? popup.implicitWidth : 0
    readonly property bool ownsPage: !controller.pageScreen || controller.pageScreen === screen.name
    readonly property var screenState: ShellState.forScreen(screen)
    readonly property var screenMonitor: Hypr.monitorFor(screen)
    readonly property var active: Hypr.activeToplevel
    readonly property var info: active?.lastIpcObject ?? null
    readonly property bool isFocusedScreen: root.screen.name === (Hypr.focusedMonitor?.name ?? "")
    readonly property bool hasFullscreen: screenMonitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject?.fullscreen > 1) ?? false
    readonly property string appName: friendlyName(info?.class ?? "")
    readonly property var workspaceWindows: active?.workspace?.toplevels?.values ?? []

    function friendlyName(appClass) {
        const raw = String(appClass).replace(/^com\./, "").split(".").pop();
        const known = {"helium": "Helium", "ghostty": "Ghostty", "T3Code": "T3 Code", "vesktop": "Vesktop", "org.kde.dolphin": "Files"};
        return known[appClass] ?? known[raw] ?? raw.replace(/[-_]/g, " ").replace(/\b\w/g, c => c.toUpperCase());
    }
    function toggleAppMenu() {
        if (controller.page !== "idle")
            controller.dismiss();
        expanded = !expanded;
    }

    function dispatchWindow(command) {
        if (info?.address)
            Hypr.dispatch(command + " address:" + info.address);
    }

    function togglePage(page) {
        expanded = false;
        if (ownsPage && controller.page === page)
            controller.dismiss();
        else
            controller.open(page, screen.name);
    }

    color: "transparent"
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: appMenu.visible ? appMenu.y + appMenu.height + 16 : Tokens.barBottom
    exclusiveZone: Tokens.barBottom
    WlrLayershell.namespace: "caelestia-active-pill"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: root.expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region {
        item: bar
        radius: root.seamWidth > 0 ? 0 : bar.radius
        Region {
            item: root.expanded ? appMenu : null
            radius: 0
            intersection: Intersection.Combine
        }
    }

    onActiveChanged: if (!active) expanded = false
    onIsFocusedScreenChanged: if (!isFocusedScreen) expanded = false
    HyprlandFocusGrab { active: root.expanded; windows: [root]; onCleared: root.expanded = false }

    Item {
        id: bar
        readonly property int radius: 11
        readonly property real seamStart: Math.max(0.5, root.seamX - x + 0.5)
        readonly property real seamEnd: Math.min(width - 0.5, root.seamX - x + root.seamWidth - 0.5)
        readonly property bool touchesLeft: root.seamWidth > 0 && seamStart <= 0.5
        readonly property bool touchesRight: root.seamWidth > 0 && seamEnd >= width - 0.5
        readonly property string topEdge: {
            const w = width - 0.5;
            const r = radius;
            const bottom = height;
            const left = touchesLeft ? bottom : bottom - r;
            const right = touchesRight ? bottom : bottom - r;
            return `M 0.5 ${left} V ${r} Q 0.5 0.5 ${r} 0.5 H ${w - r} Q ${w} 0.5 ${w} ${r} V ${right}`;
        }
        readonly property string rightCorner: touchesRight ? "" : `Q ${width - 0.5} ${height - 0.5} ${width - radius} ${height - 0.5}`
        readonly property string leftCorner: touchesLeft ? "" : `Q 0.5 ${height - 0.5} 0.5 ${height - radius}`
        x: Tokens.barInset
        y: Tokens.topMargin
        width: parent.width - 2 * x
        height: Tokens.compactHeight

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: Tokens.barSurface
                PathSvg {
                    path: {
                        const bottom = bar.height;
                        const right = bar.touchesRight ? "" : `${bar.rightCorner} V ${bottom}`;
                        const left = bar.touchesLeft ? "H 0.5" : `H ${bar.radius} V ${bottom - 0.5} ${bar.leftCorner}`;
                        return `${bar.topEdge} ${right} ${left} Z`;
                    }
                }
            }
            ShapePath {
                strokeWidth: 1
                strokeColor: Tokens.frameBorder
                fillColor: "transparent"
                PathSvg {
                    path: {
                        const y = bar.height - 0.5;
                        const topAndRight = `${bar.topEdge} ${bar.rightCorner}`;
                        if (root.seamWidth === 0)
                            return `${topAndRight} H ${bar.radius} ${bar.leftCorner} Z`;
                        const right = bar.touchesRight ? topAndRight : `${topAndRight} H ${bar.seamEnd}`;
                        return bar.touchesLeft ? right : `${right} M ${bar.seamStart} ${y} H ${bar.radius} ${bar.leftCorner}`;
                    }
                }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            BarButton {
                icon: "launcher"
                label: "Applications"
                onClicked: {
                    root.expanded = false;
                    if (root.controller.page !== "idle")
                        root.controller.dismiss();
                    root.screenState.launcher = !root.screenState.launcher;
                }
            }

            Rectangle {
                visible: identity.visible
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 15
                color: Tokens.separator
            }

            Rectangle {
                id: identity
                visible: root.isFocusedScreen && !!root.active && !root.hasFullscreen
                width: appIdentity.implicitWidth + 14
                height: 28
                radius: 7
                color: root.expanded || appHover.hovered ? Tokens.hover : "transparent"

                Row {
                    id: appIdentity
                    anchors.centerIn: parent
                    spacing: 7
                    IconImage {
                        width: 17
                        height: 17
                        anchors.verticalCenter: parent.verticalCenter
                        source: Icons.getAppIcon(root.info?.class ?? "", "application-x-executable")
                    }
                    GlassLabel {
                        width: Math.min(140, implicitWidth, Math.max(48, root.width / 6))
                        text: root.appName
                        font.weight: Tokens.semibold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                HoverHandler { id: appHover }
                TapHandler { onTapped: root.toggleAppMenu() }
                Accessible.role: Accessible.Button
                Accessible.name: root.appName + " window actions"
                Accessible.onPressAction: root.toggleAppMenu()
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: desktops.implicitWidth + 12
                height: 24
                radius: 8
                color: "#26000000"

                Row {
                    id: desktops
                    anchors.centerIn: parent
                    spacing: 1

                    Repeater {
                        model: 5
                        Item {
                            id: desktop
                            required property int index
                            readonly property bool selected: root.screenMonitor?.activeWorkspace?.id === index + 1
                            readonly property bool occupied: Hypr.workspaces.values.some(ws => ws.id === index + 1 && ws.toplevels.values.length > 0)
                            width: 17
                            height: 24
                            Rectangle {
                                anchors.centerIn: parent
                                width: desktop.selected ? 13 : 5
                                height: 5
                                radius: 3
                                color: desktop.selected ? Tokens.text : desktop.occupied || desktopHover.hovered ? Tokens.secondary : Tokens.tertiary
                                Behavior on width { NumberAnimation { duration: Tokens.fast; easing.type: Tokens.easing } }
                            }
                            HoverHandler { id: desktopHover }
                            TapHandler { onTapped: Hypr.focusWorkspace(desktop.index + 1) }
                            Accessible.role: Accessible.Button
                            Accessible.name: "Workspace " + (index + 1)
                            Accessible.onPressAction: Hypr.focusWorkspace(index + 1)
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: clock.implicitWidth + 26
            height: 27
            radius: height / 2
            color: clockHover.hovered ? Tokens.hover : "#31000000"

            Row {
                id: clock
                anchors.centerIn: parent
                spacing: 7
                GlassLabel {
                    text: Time.format("HH:mm")
                    font.pixelSize: Tokens.clock
                    font.weight: Tokens.semibold
                    anchors.verticalCenter: parent.verticalCenter
                }
                GlassLabel {
                    visible: root.controller.deadline > 0
                    text: Math.floor(root.controller.secondsLeft / 60).toString().padStart(2, "0") + ":" + (root.controller.secondsLeft % 60).toString().padStart(2, "0")
                    color: Tokens.amber
                    font.pixelSize: Tokens.caption
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            HoverHandler { id: clockHover }
            TapHandler { onTapped: root.togglePage("overview") }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.togglePage("controls") }
            WheelHandler { onWheel: event => {
                    if (event.angleDelta.y)
                        Audio.setVolume(Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05));
                } }
            Accessible.role: Accessible.Button
            Accessible.name: "Clock and overview"
            Accessible.onPressAction: root.togglePage("overview")
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            TrayItems {
                id: tray
                visible: root.isFocusedScreen && !root.hasFullscreen
                anchors.verticalCenter: parent.verticalCenter
                window: root
            }
            Rectangle {
                visible: tray.visible && tray.implicitWidth > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 14
                color: Tokens.separator
            }
            Rectangle {
                visible: root.controller.microphoneActive || root.controller.cameraActive
                anchors.verticalCenter: parent.verticalCenter
                width: 5
                height: 5
                radius: 3
                color: root.controller.cameraActive ? Tokens.green : Tokens.amber
                Accessible.name: root.controller.cameraActive ? "Camera active" : "Microphone active"
            }
            BarButton {
                icon: Nmcli.wifiEnabled && Nmcli.isConnected ? "wifi" : "wifiOff"
                label: "Network controls"
                onClicked: root.togglePage("controls")
            }
            BarButton {
                icon: Audio.muted ? "mute" : "speaker"
                label: "Sound controls"
                onClicked: root.togglePage("controls")
                WheelHandler { onWheel: event => {
                    if (event.angleDelta.y)
                        Audio.setVolume(Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05));
                } }
            }
            BarButton {
                visible: UPower.displayDevice.isLaptopBattery
                icon: "battery"
                label: "Battery " + Math.round(UPower.displayDevice.percentage * 100) + "%"
                onClicked: root.togglePage("controls")
            }
            BarButton {
                icon: PersistentState.doNotDisturb ? "moon" : "notifications"
                label: "Notifications"
                selected: root.controller.page === "notifications" && root.ownsPage
                onClicked: root.togglePage("notifications")
            }
            BarButton {
                icon: "controls"
                label: "Control Center"
                selected: root.controller.page === "controls" && root.ownsPage
                onClicked: root.togglePage("controls")
            }
            BarButton {
                icon: "power"
                label: "Session options"
                onClicked: root.togglePage("system")
            }
        }
    }

    component BarButton: Rectangle {
        id: button
        required property string icon
        required property string label
        property bool selected: false
        signal clicked
        width: 29
        height: 28
        radius: 7
        color: tap.pressed ? Tokens.pressed : selected || hover.hovered ? Tokens.hover : "transparent"

        Symbol { anchors.centerIn: parent; name: button.icon; size: 18; color: "#edf2fa" }
        HoverHandler { id: hover }
        TapHandler { id: tap; onTapped: button.clicked() }
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: clicked()
    }

    PanelFrame {
        id: appMenu
        visible: root.expanded
        attached: true
        x: Tokens.barInset
        y: Tokens.barEdge
        width: Math.min(350, root.width - 2 * Tokens.barInset)
        height: panel.implicitHeight + 2 * Tokens.padding
        radius: Tokens.panelRadius
        focus: root.expanded
        Keys.onEscapePressed: root.expanded = false

        ColumnLayout {
            id: panel
            anchors.fill: parent
            anchors.margins: Tokens.padding
            spacing: 11
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Tokens.fast } }

            RowLayout {
                Layout.fillWidth: true; spacing: 11
                Rectangle {
                    width: 40; height: 40; radius: 12; color: Tokens.control
                    IconImage { anchors.centerIn: parent; width: 24; height: 24; source: Icons.getAppIcon(root.info?.class ?? "", "application-x-executable") }
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 1
                    GlassLabel { text: root.appName; font.pixelSize: Tokens.title; font.weight: Tokens.semibold }
                    GlassLabel { Layout.fillWidth: true; text: root.info?.title ?? ""; color: Tokens.secondary; font.pixelSize: Tokens.caption; maximumLineCount: 1 }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                GlassButton { Layout.fillWidth: true; text: root.info?.floating ? "Tile" : "Float"; onClicked: root.dispatchWindow("togglefloating") }
                GlassButton { Layout.fillWidth: true; text: root.info?.fullscreen ? "Restore" : "Full screen"; onClicked: root.dispatchWindow("fullscreen 1,") }
                GlassButton { Layout.fillWidth: true; text: "Close"; onClicked: { root.dispatchWindow("closewindow"); root.expanded = false; } }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Tokens.separator }
            RowLayout {
                Layout.fillWidth: true
                GlassLabel { text: "DESKTOPS"; color: Tokens.tertiary; font.pixelSize: 10; font.weight: Tokens.semibold; Layout.fillWidth: true }
                GlassLabel { text: "Current " + (root.active?.workspace?.name ?? "—"); color: Tokens.secondary; font.pixelSize: 11 }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Repeater {
                    model: 5
                    GlassButton {
                        required property int index
                        Layout.fillWidth: true; text: String(index + 1); selected: Hypr.activeWsId === index + 1
                        onClicked: { Hypr.focusWorkspace(index + 1); root.expanded = false; }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                GlassButton { Layout.fillWidth: true; text: "Move left"; onClicked: root.dispatchWindow("movetoworkspace r-1,") }
                GlassButton { Layout.fillWidth: true; text: "Move right"; onClicked: root.dispatchWindow("movetoworkspace r+1,") }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Tokens.separator }
            RowLayout {
                Layout.fillWidth: true
                GlassLabel { text: "Workspace windows"; color: Tokens.secondary; Layout.fillWidth: true }
                GlassLabel { text: String(root.workspaceWindows.length); font.weight: Tokens.semibold }
            }
            GlassLabel {
                Layout.fillWidth: true
                text: (root.info?.floating ? "Floating" : "Tiled") + " · " + (root.info?.size ? root.info.size[0] : "—") + " × " + (root.info?.size ? root.info.size[1] : "—")
                color: Tokens.tertiary; font.pixelSize: 11
            }
        }
    }
}
