import QtQuick
import QtQuick.Shapes
import Ryoku.PluginKit.Singletons

// Monochrome vector neural-chip mark drawn with QtQuick.Shapes so it stays
// crisp at every DPI/scale and retints live with the active desktop palette.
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

        // Outer chip body + pins
        ShapePath {
            strokeColor: "transparent"
            fillColor: root.color
            fillRule: ShapePath.OddEvenFill
            PathSvg {
                path: "M22 6H26V12H22Z M30 6H34V12H30Z M38 6H42V12H38Z " +
                      "M22 52H26V58H22Z M30 52H34V58H30Z M38 52H42V58H38Z " +
                      "M6 22H12V26H6Z M6 30H12V34H6Z M6 38H12V42H6Z " +
                      "M52 22H58V26H52Z M52 30H58V34H52Z M52 38H58V42H52Z " +
                      "M18 14H46C48.2 14 50 15.8 50 18V46C50 48.2 48.2 50 46 50H18C15.8 50 14 48.2 14 46V18C14 15.8 15.8 14 18 14Z " +
                      "M21 19C19.9 19 19 19.9 19 21V43C19 44.1 19.9 45 21 45H43C44.1 45 45 44.1 45 43V21C45 19.9 44.1 19 43 19Z"
            }
        }

        // Inner 4-point neural spark
        ShapePath {
            strokeColor: "transparent"
            fillColor: root.color
            PathSvg {
                path: "M32 21C32.8 27.2 36.8 31.2 43 32C36.8 32.8 32.8 36.8 32 43C31.2 36.8 27.2 32.8 21 32C27.2 31.2 31.2 27.2 32 21Z"
            }
        }
    }
}
