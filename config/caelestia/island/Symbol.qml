pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name: "today"
    property color color: Tokens.text
    property real size: 20
    readonly property var paths: ({
            launcher: "M6 4 H8 Q10 4 10 6 V8 Q10 10 8 10 H6 Q4 10 4 8 V6 Q4 4 6 4 Z M16 4 H18 Q20 4 20 6 V8 Q20 10 18 10 H16 Q14 10 14 8 V6 Q14 4 16 4 Z M6 14 H8 Q10 14 10 16 V18 Q10 20 8 20 H6 Q4 20 4 18 V16 Q4 14 6 14 Z M16 14 H18 Q20 14 20 16 V18 Q20 20 18 20 H16 Q14 20 14 18 V16 Q14 14 16 14 Z",
            wifi: "M2 8 Q12 0 22 8 M5 12 Q12 6 19 12 M8 16 Q12 12 16 16 M12 20 L12 20.1",
            wifiOff: "M3 8 Q12 2 21 8 M6 12 Q12 8 18 12 M9 16 Q12 14 15 16 M12 20 L12 20.1 M4 3 L21 21",
            speaker: "M3 9 L7 9 L12 5 L12 19 L7 15 L3 15 Z M15 9 Q19 12 15 15 M17 6 Q24 12 17 18",
            mute: "M3 9 L7 9 L12 5 L12 19 L7 15 L3 15 Z M16 9 L22 15 M22 9 L16 15",
            bluetooth: "M6 6 L17 17 L12 21 L12 3 L17 7 L6 18",
            moon: "M20 15 A8.5 8.5 0 0 1 9 4 A8.5 8.5 0 1 0 20 15 Z",
            power: "M12 3 L12 11 M8 6 A8 8 0 1 0 16 6",
            sun: "M12 8 A4 4 0 1 0 12 16 A4 4 0 1 0 12 8 M12 2 L12 4 M12 20 L12 22 M2 12 L4 12 M20 12 L22 12 M5 5 L6.5 6.5 M17.5 17.5 L19 19 M5 19 L6.5 17.5 M17.5 6.5 L19 5",
            mic: "M9 6 A3 3 0 0 1 15 6 L15 12 A3 3 0 0 1 9 12 Z M6 11 L6 12 A6 6 0 0 0 18 12 L18 11 M12 18 L12 22 M9 22 L15 22",
            battery: "M4 7 L19 7 Q21 7 21 9 L21 15 Q21 17 19 17 L4 17 Q2 17 2 15 L2 9 Q2 7 4 7 M23 10 L23 14 M6 10 L11 10 L11 14 L6 14 Z",
            today: "M6 3 L6 7 M18 3 L18 7 M4 10 L20 10 M5 5 L19 5 Q21 5 21 7 L21 20 Q21 22 19 22 L5 22 Q3 22 3 20 L3 7 Q3 5 5 5 M7 14 L10 14 M14 14 L17 14 M7 18 L10 18",
            controls: "M3 6 L8 6 M14 6 L21 6 M3 18 L10 18 M16 18 L21 18 M11 3 A3 3 0 1 0 11 9 A3 3 0 1 0 11 3 M13 15 A3 3 0 1 0 13 21 A3 3 0 1 0 13 15",
            media: "M9 17 L9 5 L20 3 L20 15 M9 8 L20 6 M6 16 A3 2.5 0 1 0 6 21 A3 2.5 0 1 0 6 16 M17 14 A3 2.5 0 1 0 17 19 A3 2.5 0 1 0 17 14",
            notifications: "M9 20 Q12 23 15 20 M5 17 L19 17 L17 14 L17 9 Q17 4 12 4 Q7 4 7 9 L7 14 Z M12 2 L12 4",
            more: "M5 11 A1 1 0 1 0 5 13 A1 1 0 1 0 5 11 M12 11 A1 1 0 1 0 12 13 A1 1 0 1 0 12 11 M19 11 A1 1 0 1 0 19 13 A1 1 0 1 0 19 11",
            close: "M7 7 L17 17 M17 7 L7 17",
            search: "M10.5 4 A6.5 6.5 0 1 0 10.5 17 A6.5 6.5 0 1 0 10.5 4 M15.5 15.5 L21 21",
            equal: "M5 9 L19 9 M5 15 L19 15",
            terminal: "M5 7 L10 12 L5 17 M12 17 L19 17",
            return: "M19 6 L19 12 Q19 16 15 16 L6 16 M9 12 L5 16 L9 20",
            "arrow.right": "M5 12 L19 12 M14 7 L19 12 L14 17",
            ellipsis: "M5 11 A1 1 0 1 0 5 13 A1 1 0 1 0 5 11 M12 11 A1 1 0 1 0 12 13 A1 1 0 1 0 12 11 M19 11 A1 1 0 1 0 19 13 A1 1 0 1 0 19 11",
            previous: "M6 5 L6 19 M19 5 L9 12 L19 19 Z",
            next: "M18 5 L18 19 M5 5 L15 12 L5 19 Z",
            play: "M8 5 L19 12 L8 19 Z",
            pause: "M8 5 L11 5 L11 19 L8 19 Z M14 5 L17 5 L17 19 L14 19 Z"
        })
    implicitWidth: size
    implicitHeight: size
    Shape {
        width: 24
        height: 24
        scale: root.width / 24
        transformOrigin: Item.TopLeft
        ShapePath {
            strokeColor: root.color
            strokeWidth: ["previous", "next", "play", "pause"].includes(root.name) ? 1.9 : 1.5
            fillColor: ["previous", "next", "play", "pause"].includes(root.name) ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: root.paths[root.name] ?? root.paths.more
            }
        }
    }
}
