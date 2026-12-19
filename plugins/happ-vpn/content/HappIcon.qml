pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Ryoku.PluginKit.Singletons

// Monochrome vector Happ sliced-H mark drawn with QtQuick.Shapes so it stays
// sharp at any DPI/scale and adapts live to the active Ryoku theme palette.
Item {
    id: root

    property color color: Theme.accent

    readonly property real u: Math.min(width, height) / 64

    Shape {
        width: 64
        height: 64
        scale: root.u
        transformOrigin: Item.TopLeft
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: root.color
            PathSvg {
                path: "M13.5 0.4 L27.6 0.4 L26.2 7.6 L9.5 24.4 Z M42.2 0.4 L56.4 0.4 L54.9 7.6 L38.2 24.4 Z M28.7 8.4 L25.8 26.5 L36.4 26.5 L25.8 37.1 L23.6 37.1 L23.3 39.3 L6.2 56.4 L11.6 25.5 Z M57.5 8.4 L52.4 39.3 L35.3 56.4 L38.2 37.1 L28.4 37.1 L38.9 26.5 L40.4 26.5 L40.4 25.5 Z M25.8 40.0 L21.8 63.3 L8.0 63.3 L9.1 56.7 Z M54.9 40.0 L50.9 63.3 L36.7 63.3 L38.2 56.7 Z"
            }
        }
    }
}
