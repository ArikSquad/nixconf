pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Caelestia.State
import qs.services

ColumnLayout {
    id: root
    required property var controller
    required property var monitor
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 3
        Layout.rightMargin: 3

        GlassLabel {
            Layout.fillWidth: true
            text: "Control Center"
            font.pixelSize: Tokens.title
            font.weight: Tokens.semibold
        }

        Symbol {
            visible: UPower.displayDevice.isLaptopBattery
            name: "battery"
            color: Tokens.secondary
            size: 16
        }
        GlassLabel {
            visible: UPower.displayDevice.isLaptopBattery
            text: Math.round(UPower.displayDevice.percentage * 100) + "%"
            color: Tokens.secondary
            font.pixelSize: Tokens.caption
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Tile {
            Layout.fillWidth: true
            Layout.preferredWidth: 3
            Layout.preferredHeight: connectivity.implicitHeight + 8

            ColumnLayout {
                id: connectivity
                anchors.fill: parent
                anchors.margins: 4
                spacing: 1

                ToggleTile {
                    Layout.fillWidth: true
                    name: "Wi-Fi"
                    icon: "wifi"
                    active: Nmcli.wifiEnabled
                    detail: !active ? "Off" : Nmcli.isConnected ? Nmcli.activeConnection || "Connected" : "On"
                    onClicked: Nmcli.toggleWifi(null)
                }
                ToggleTile {
                    Layout.fillWidth: true
                    name: "Bluetooth"
                    icon: "bluetooth"
                    enabled: !!Bluetooth.defaultAdapter
                    active: Bluetooth.defaultAdapter?.enabled ?? false
                    detail: !enabled ? "Unavailable" : active ? "On" : "Off"
                    onClicked: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 2
            spacing: 8

            ToggleTile {
                Layout.fillWidth: true
                filled: true
                name: "Focus"
                icon: "moon"
                active: PersistentState.doNotDisturb
                detail: active ? "On" : "Off"
                onClicked: PersistentState.doNotDisturb = !PersistentState.doNotDisturb
            }
            ToggleTile {
                Layout.fillWidth: true
                filled: true
                name: "Mic mute"
                icon: "mic"
                enabled: !!Audio.source?.audio
                active: Audio.sourceMuted
                detail: !enabled ? "Unavailable" : active ? "Muted" : root.controller.microphoneActive ? "In use" : "On"
                onClicked: Audio.source.audio.muted = !Audio.sourceMuted
            }
        }
    }

    SliderTile {
        Layout.fillWidth: true
        name: "Display"
        icon: "sun"
        available: !!root.monitor
        level: root.monitor?.brightness ?? 0
        onMoved: value => root.monitor?.setBrightness(value)
    }

    SliderTile {
        Layout.fillWidth: true
        name: "Sound"
        icon: Audio.muted ? "mute" : "speaker"
        available: !!Audio.sink?.audio
        level: Audio.volume
        muted: Audio.muted
        canMute: available
        onMoved: value => Audio.setVolume(value)
        onMuteRequested: Audio.sink.audio.muted = !Audio.muted
    }

    ToggleTile {
        Layout.fillWidth: true
        visible: !!Players.active?.trackTitle
        filled: true
        icon: "media"
        name: Players.active?.trackTitle ?? ""
        detail: Players.active?.trackArtist || Players.active?.identity || "Now playing"
        onClicked: root.controller.open("media")
    }

    component Tile: Rectangle {
        property bool filled: true
        radius: 13
        color: filled ? Tokens.tile : "transparent"
        border.width: filled ? 0.5 : 0
        border.color: "#27ffffff"
    }

    component ToggleTile: Tile {
        id: tile
        required property string name
        required property string icon
        property string detail: ""
        property bool active: false
        signal clicked

        implicitHeight: 46
        activeFocusOnTab: enabled
        Keys.onSpacePressed: clicked()
        Keys.onReturnPressed: clicked()
        filled: false
        color: tileTap.pressed ? Tokens.pressed : tileHover.hovered || activeFocus ? Tokens.hover : filled ? Tokens.tile : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 7
            spacing: 7

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 14
                color: tile.active ? "#246cd5" : Tokens.selected

                Symbol {
                    anchors.centerIn: parent
                    name: tile.icon
                    size: 16
                    color: tile.enabled ? Tokens.text : Tokens.secondary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                GlassLabel {
                    Layout.fillWidth: true
                    text: tile.name
                    font.weight: Tokens.semibold
                }
                GlassLabel {
                    Layout.fillWidth: true
                    text: tile.detail
                    color: Tokens.secondary
                    font.pixelSize: 11
                }
            }
        }

        HoverHandler { id: tileHover }
        TapHandler { id: tileTap; onTapped: tile.clicked() }
        Accessible.role: Accessible.Button
        Accessible.name: name + ", " + detail
        Accessible.onPressAction: clicked()
    }

    component SliderTile: Tile {
        id: tile
        required property string name
        required property string icon
        required property real level
        required property bool available
        property bool canMute: false
        property bool muted: false
        signal moved(real value)
        signal muteRequested

        implicitHeight: 63

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 9
            spacing: 2

            RowLayout {
                Layout.fillWidth: true

                GlassLabel {
                    Layout.fillWidth: true
                    text: tile.name
                    font.weight: Tokens.semibold
                }
                GlassLabel {
                    text: !tile.available ? "Unavailable" : tile.muted ? "Muted" : Math.round(tile.level * 100) + "%"
                    color: Tokens.secondary
                    font.pixelSize: 11
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 7
                    color: muteHover.hovered || activeFocus ? Tokens.hover : "transparent"
                    activeFocusOnTab: tile.canMute
                    Keys.onSpacePressed: if (tile.canMute) tile.muteRequested()
                    Keys.onReturnPressed: if (tile.canMute) tile.muteRequested()

                    Symbol { anchors.centerIn: parent; name: tile.icon; color: Tokens.secondary; size: 16 }
                    HoverHandler { id: muteHover; enabled: tile.canMute }
                    TapHandler { enabled: tile.canMute; onTapped: tile.muteRequested() }
                    Accessible.ignored: !tile.canMute
                    Accessible.role: Accessible.Button
                    Accessible.name: tile.muted ? "Unmute" : "Mute"
                    Accessible.onPressAction: tile.muteRequested()
                }

                Meter {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    value: tile.level
                    enabled: tile.available
                    Accessible.name: tile.name
                    onMoved: tile.moved(value)
                }
            }
        }
    }
}
