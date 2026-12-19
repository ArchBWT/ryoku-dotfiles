pragma ComponentBehavior: Bound
import QtQuick
import Ryoku.PluginKit.Singletons

// Bar glyph for Happ VPN. Displays the vector Happ mark and a compact live
// region/status tag (e.g. USA, NL, Off). Left-click opens the quick-access
// panel; right/middle-click refreshes status without mutating anything.
Item {
    id: root

    property var pluginApi
    property var screen
    property bool active: false
    property string density: "glyph"
    property real s: 1
    property real widthBudget: 0
    property bool open: false
    property real reveal: 0
    property bool tabActive: false
    signal requestClose()

    readonly property var service: pluginApi ? pluginApi.mainInstance : null
    readonly property bool loaded: service ? service.loaded : false
    readonly property bool running: service ? service.running : false
    readonly property bool connected: service ? service.connected : false
    readonly property bool busy: service ? service.busy : false
    readonly property bool showLabel: service ? service.showLabel : true
    readonly property string iconTone: service ? service.iconTone : "accent"
    readonly property string shortTag: service ? service.shortTag : "Happ"

    readonly property color markColor: {
        if (!root.loaded || !root.running)
            return Theme.dim;
        if (!root.connected)
            return Theme.dim;
        return root.iconTone === "foreground" ? Theme.bright : Theme.accent;
    }

    readonly property color labelColor: {
        if (!root.loaded || !root.running || !root.connected)
            return Theme.dim;
        return Theme.bright;
    }

    implicitWidth: root.widthBudget > 0 ? Math.min(row.implicitWidth, root.widthBudget) : row.implicitWidth
    implicitHeight: Math.max(row.implicitHeight, 20 * root.s)

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6 * root.s

        HappIcon {
            anchors.verticalCenter: parent.verticalCenter
            width: 14 * root.s
            height: 14 * root.s
            color: root.markColor
            opacity: root.busy ? 0.55 : 1.0
            Behavior on color { ColorAnimation { duration: 180 } }
            Behavior on opacity { NumberAnimation { duration: 140 } }
        }

        // Subtle live status dot when connected
        Rectangle {
            visible: root.connected
            anchors.verticalCenter: parent.verticalCenter
            width: 5 * root.s
            height: 5 * root.s
            radius: width / 2
            color: Theme.accent
        }

        Text {
            visible: root.showLabel && root.density !== "compact"
            anchors.verticalCenter: parent.verticalCenter
            text: root.loaded ? root.shortTag : "Happ"
            color: root.labelColor
            font.family: Theme.mono
            font.pixelSize: 12 * root.s
            font.weight: root.connected ? Font.Bold : Font.Normal
            Behavior on color { ColorAnimation { duration: 180 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (!root.pluginApi)
                return;
            if (mouse.button === Qt.RightButton || mouse.button === Qt.MiddleButton) {
                if (root.service)
                    root.service.refresh();
                return;
            }
            if (root.open) {
                root.requestClose();
            } else if (root.pluginApi.togglePanel) {
                if (root.service)
                    root.service.refresh();
                root.pluginApi.togglePanel();
            }
        }
    }
}
