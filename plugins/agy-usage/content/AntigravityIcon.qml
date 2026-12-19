import QtQuick
import QtQuick.Shapes
import Ryoku.PluginKit.Singletons

// Monochrome vector Antigravity mark drawn with QtQuick.Shapes (same pattern as
// Ryoku.PluginKit's GlyphIcon), so it stays crisp at any DPI/scale and retints
// live whenever the desktop theme or wallpaper palette changes.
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
                path: "M19 20L13 39C10.412 47.194 7.151 53.390 5 56C3.319 58.040 3.284 59.709 5 60C6.490 60.253 9 58 9 58C9 58 16.475 51.356 20 43C23.939 33.662 32 35 32 35C32 35 39.061 33.662 43 43C46.525 51.356 55 58 55 58C55 58 57.510 60.253 59 60C60.716 59.709 60.681 58.040 59 56C56.849 53.390 52.187 47.310 50 39L45 20C40.660 3.510 32 4 32 4C32 4 24.041 4.036 19 20Z"
            }
        }
    }
}
