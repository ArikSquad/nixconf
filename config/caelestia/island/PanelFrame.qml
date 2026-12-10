pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property int radius: Tokens.panelRadius
    property bool attached: false
    readonly property string lowerEdge: {
        const w = width - 0.5;
        const h = height - 0.5;
        const r = Math.min(radius, h / 2);
        return `V ${h - r} Q ${w} ${h} ${w - r} ${h} H ${r + 0.5} Q 0.5 ${h} 0.5 ${h - r}`;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Tokens.panelSurface
            strokeColor: Tokens.frameBorder
            strokeWidth: 1
            PathSvg {
                path: {
                    const w = root.width - 0.5;
                    const r = Math.min(root.radius, root.height / 2);
                    if (root.attached)
                        return `M ${w} 0 ${root.lowerEdge} V 0`;
                    return `M ${w} ${r} ${root.lowerEdge} V ${r} Q 0.5 0.5 ${r} 0.5 H ${w - r} Q ${w} 0.5 ${w} ${r} Z`;
                }
            }
        }
    }
}
