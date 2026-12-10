pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services

RowLayout {
    id: root
    required property string mode
    required property var notification
    readonly property bool isNotification: mode === "notification"
    readonly property var player: Players.active
    property var heldNotification: null
    signal opened
    signal dismissed

    function holdCurrent() {
        const previous = heldNotification;
        const next = isNotification ? notification : null;
        if (previous === next)
            return;
        heldNotification = next;
        if (heldNotification) {
            heldNotification.lock(root);
            if (hover.hovered)
                heldNotification.timer.stop();
        }
        if (previous) {
            if (!previous.closed)
                previous.timer.restart();
            previous.unlock(root);
        }
    }

    onNotificationChanged: holdCurrent()
    onIsNotificationChanged: holdCurrent()
    Component.onCompleted: holdCurrent()
    Component.onDestruction: {
        if (heldNotification) {
            if (!heldNotification.closed)
                heldNotification.timer.restart();
            heldNotification.unlock(root);
        }
    }

    spacing: 9

    Rectangle {
        Layout.preferredWidth: 34
        Layout.preferredHeight: 34
        radius: 8
        color: Tokens.tile

        Symbol {
            anchors.centerIn: parent
            visible: appIcon.status !== Image.Ready
            name: root.isNotification ? "notifications" : "media"
            size: 18
            color: root.isNotification ? Tokens.text : Tokens.accent
        }
        IconImage {
            id: appIcon
            anchors.centerIn: parent
            width: 23
            height: 23
            asynchronous: true
            source: {
                const icon = root.isNotification ? root.notification?.appIcon : "";
                if (!icon)
                    return "";
                return icon.startsWith("/") || icon.includes("://") ? icon : Quickshell.iconPath(icon, true);
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 38
        spacing: 1

        GlassLabel {
            Layout.fillWidth: true
            text: root.isNotification ? root.notification?.summary || root.notification?.appName || "Notification" : root.player?.trackTitle ?? ""
            font.weight: Tokens.semibold
            maximumLineCount: 1
        }
        GlassLabel {
            Layout.fillWidth: true
            readonly property string body: (root.notification?.body ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()
            text: root.isNotification
                ? [root.notification?.appName, body].filter(Boolean).join(" · ")
                : root.player?.trackArtist || root.player?.identity || "Now playing"
            color: Tokens.secondary
            font.pixelSize: Tokens.caption
            maximumLineCount: 1
        }
        TapHandler { onTapped: root.opened() }
        Accessible.role: Accessible.Button
        Accessible.name: root.isNotification ? "Open notifications" : "Open now playing"
        Accessible.onPressAction: root.opened()
    }

    Rectangle {
        Layout.preferredWidth: 28
        Layout.preferredHeight: 28
        radius: 7
        color: dismissHover.hovered ? Tokens.hover : "transparent"
        Symbol { anchors.centerIn: parent; name: "close"; size: 16; color: Tokens.secondary }
        HoverHandler { id: dismissHover }
        TapHandler { onTapped: root.dismissed() }
        Accessible.role: Accessible.Button
        Accessible.name: "Dismiss banner"
        Accessible.onPressAction: root.dismissed()
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (!root.heldNotification || root.heldNotification.closed)
                return;
            if (hovered)
                root.heldNotification.timer.stop();
            else
                root.heldNotification.timer.restart();
        }
    }
}
