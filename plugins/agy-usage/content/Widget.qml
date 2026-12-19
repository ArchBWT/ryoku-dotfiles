pragma ComponentBehavior: Bound
import QtQuick
import Ryoku.PluginKit.Singletons

// Bar glyph displaying Antigravity CLI 5-hour quota limits for Gemini & Opus.
// Left-click toggles the detail panel; right/middle-click refreshes immediately.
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
    readonly property bool fresh: service ? service.fresh : false
    readonly property bool refreshing: service ? service.refreshing : false
    readonly property bool showCountdown: service ? service.showCountdown : false
    readonly property string iconTone: service ? service.iconTone : "accent"

    readonly property int gemPct: service ? service.pctFor(service.gemini5hRem, service.gemini5hUsed) : 0
    readonly property int opusPct: service ? service.pctFor(service.opus5hRem, service.opus5hUsed) : 0
    readonly property string gemSev: service ? service.severityFor(service.gemini5hRem) : "ok"
    readonly property string opusSev: service ? service.severityFor(service.opus5hRem) : "ok"
    readonly property string gemReset: (service && showCountdown) ? service.formatReset(service.gemini5hResetEpoch) : ""
    readonly property string opusReset: (service && showCountdown) ? service.formatReset(service.opus5hResetEpoch) : ""
    readonly property color markColor: {
        if (root.loaded && (root.gemSev === "low" || root.opusSev === "low"))
            return Theme.sun;
        return root.iconTone === "foreground" ? Theme.bright : Theme.accent;
    }

    function toneFor(sev) {
        if (!root.loaded)
            return Theme.dim;
        if (sev === "low")
            return Theme.sun;
        if (sev === "warn")
            return Theme.gold;
        return Theme.bright;
    }

    implicitWidth: root.widthBudget > 0 ? Math.min(row.implicitWidth, root.widthBudget) : row.implicitWidth
    implicitHeight: Math.max(row.implicitHeight, 20 * root.s)

    opacity: (!root.loaded || root.fresh) ? 1.0 : 0.55
    Behavior on opacity { NumberAnimation { duration: 160 } }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7 * root.s

        // Theme-adaptive vector Antigravity logo mark
        AntigravityIcon {
            anchors.verticalCenter: parent.verticalCenter
            width: 14 * root.s
            height: 14 * root.s
            color: root.markColor
            opacity: root.refreshing ? 0.55 : 1.0
            Behavior on color { ColorAnimation { duration: 200 } }
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        // Gemini 5h chip
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * root.s

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Gem"
                color: root.toneFor(root.gemSev)
                font.family: Theme.mono
                font.pixelSize: 12 * root.s
                font.weight: Font.Bold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.loaded
                    ? (root.gemPct + "%" + (root.gemReset ? " \u00B7 " + root.gemReset : ""))
                    : "\u2026"
                color: root.toneFor(root.gemSev)
                font.family: Theme.mono
                font.pixelSize: 12 * root.s
            }
        }

        // Divider matching built-in AI widget
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 12 * root.s
            color: Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.30)
        }

        // Opus 5h chip
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * root.s

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Opus"
                color: root.toneFor(root.opusSev)
                font.family: Theme.mono
                font.pixelSize: 12 * root.s
                font.weight: Font.Bold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.loaded
                    ? (root.opusPct + "%" + (root.opusReset ? " \u00B7 " + root.opusReset : ""))
                    : "\u2026"
                color: root.toneFor(root.opusSev)
                font.family: Theme.mono
                font.pixelSize: 12 * root.s
            }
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
            if (root.open)
                root.requestClose();
            else if (root.pluginApi.togglePanel)
                root.pluginApi.togglePanel();
        }
    }
}
