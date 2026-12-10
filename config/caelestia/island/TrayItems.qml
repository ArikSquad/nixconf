pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.utils

Row {
    id: root
    required property PanelWindow window
    spacing: 2
    readonly property var visibleItems: SystemTray.items.values.filter(item => item.status !== Status.Passive)

    Repeater {
        model: ScriptModel { values: root.visibleItems }

        Rectangle {
            id: trayItem
            required property var modelData
            width: 26
            height: 26
            radius: 9
            color: trayHover.hovered ? Tokens.hover : "transparent"

            IconImage {
                anchors.centerIn: parent
                width: 16
                height: 16
                source: Icons.getTrayIcon(trayItem.modelData.id, trayItem.modelData.icon)
            }

            HoverHandler { id: trayHover }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onWheel: wheel => trayItem.modelData.scroll(wheel.angleDelta.y || wheel.angleDelta.x, wheel.angleDelta.y === 0)
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) {
                        trayItem.modelData.secondaryActivate();
                    } else if (mouse.button === Qt.RightButton || trayItem.modelData.onlyMenu) {
                        if (trayItem.modelData.hasMenu) {
                            const position = trayItem.mapToItem(root.window.contentItem, trayItem.width, trayItem.height);
                            trayItem.modelData.display(root.window, Math.round(position.x), Math.round(position.y));
                        }
                    } else {
                        trayItem.modelData.activate();
                    }
                }
            }
        }
    }
}
