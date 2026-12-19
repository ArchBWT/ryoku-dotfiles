pragma ComponentBehavior: Bound
import QtQuick
import Ryoku.PluginKit.Singletons

// Detail panel opened beneath the bar glyph. Shows Antigravity CLI 5-hour
// limits (primary) and weekly limits (secondary) for Gemini and Opus, plus
// reset countdowns and a manual refresh action.
Item {
    id: root

    property var pluginApi
    property string density: "full"
    property real s: 1
    property real widthBudget: 340
    property bool active: false

    readonly property var service: pluginApi ? pluginApi.mainInstance : null
    readonly property bool loaded: service ? service.loaded : false
    readonly property bool fresh: service ? service.fresh : false
    readonly property bool refreshing: service ? service.refreshing : false
    readonly property string errorText: service ? service.errorText : ""
    readonly property string displayMode: service ? service.displayMode : "remaining"
    readonly property string updatedText: service ? service.formatAgo(service.fetchedAt) : ""

    implicitWidth: root.widthBudget
    implicitHeight: col.implicitHeight + 8 * root.s

    function barTone(rem) {
        if (rem <= 15) return Theme.sun;
        if (rem <= 35) return Theme.gold;
        return Theme.accent;
    }

    component QuotaCard: Rectangle {
        id: card
        property string title: ""
        property string subtitle: ""
        property bool hasData: false
        property int rem5h: 0
        property int used5h: 0
        property int reset5hEpoch: 0
        property bool hasWeekly: false
        property int remWeekly: 0
        property int usedWeekly: 0
        property int resetWeeklyEpoch: 0

        readonly property int shown5h: root.displayMode === "used" ? used5h : rem5h
        readonly property int shownWeekly: root.displayMode === "used" ? usedWeekly : remWeekly
        readonly property string modeWord: root.displayMode === "used" ? "used" : "left"
        readonly property string reset5hStr: root.service ? root.service.formatReset(reset5hEpoch) : ""
        readonly property string resetWeeklyStr: root.service ? root.service.formatReset(resetWeeklyEpoch) : ""
        readonly property color tone5h: root.barTone(rem5h)
        readonly property color toneWeekly: root.barTone(remWeekly)

        width: parent ? parent.width : 0
        implicitHeight: inner.implicitHeight + 20 * root.s
        radius: 8 * root.s
        color: Theme.tileBg
        border.width: 1
        border.color: Theme.hair

        Column {
            id: inner
            x: 12 * root.s
            y: 10 * root.s
            width: card.width - 24 * root.s
            spacing: 8 * root.s

            // Card header: model group + 5h headline %
            Item {
                width: parent.width
                height: Math.max(titleCol.implicitHeight, pctText.implicitHeight)

                Column {
                    id: titleCol
                    anchors.left: parent.left
                    anchors.right: pctText.left
                    anchors.rightMargin: 8 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2 * root.s

                    Text {
                        width: parent.width
                        text: card.title
                        color: Theme.bright
                        font.family: Theme.mono
                        font.pixelSize: 13 * root.s
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: card.subtitle.length > 0
                        width: parent.width
                        text: card.subtitle
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: 10 * root.s
                        elide: Text.ElideRight
                    }
                }

                Text {
                    id: pctText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.hasData ? (card.shown5h + "%") : "--"
                    color: card.hasData ? card.tone5h : Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 16 * root.s
                    font.weight: Font.Bold
                }
            }

            // 5h row label + reset countdown
            Item {
                width: parent.width
                height: 14 * root.s

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "5h limit · " + card.shown5h + "% " + card.modeWord
                    color: Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 11 * root.s
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.reset5hStr ? ("resets in " + card.reset5hStr) : (card.hasData && card.rem5h >= 100 ? "full" : "")
                    color: Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 11 * root.s
                }
            }

            // 5h progress bar
            Rectangle {
                width: parent.width
                height: 6 * root.s
                radius: 3 * root.s
                color: Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.12)

                Rectangle {
                    width: card.hasData ? parent.width * Math.max(0, Math.min(100, card.shown5h)) / 100 : 0
                    height: parent.height
                    radius: parent.radius
                    color: card.tone5h
                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                }
            }

            // Secondary weekly limit row
            Column {
                visible: card.hasWeekly
                width: parent.width
                spacing: 4 * root.s

                Item {
                    width: parent.width
                    height: 13 * root.s

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Weekly · " + card.shownWeekly + "% " + card.modeWord
                        color: Theme.dim
                        font.family: Theme.mono
                        font.pixelSize: 10 * root.s
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.resetWeeklyStr ? ("resets in " + card.resetWeeklyStr) : (card.remWeekly >= 100 ? "full" : "")
                        color: Theme.dim
                        font.family: Theme.mono
                        font.pixelSize: 10 * root.s
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 3 * root.s
                    radius: 1.5 * root.s
                    color: Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.10)

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(100, card.shownWeekly)) / 100
                        height: parent.height
                        radius: parent.radius
                        color: Qt.rgba(card.toneWeekly.r, card.toneWeekly.g, card.toneWeekly.b, 0.72)
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    Column {
        id: col
        x: 4 * root.s
        y: 4 * root.s
        width: root.width - 8 * root.s
        spacing: 10 * root.s

        // Header bar
        Item {
            width: parent.width
            height: Math.max(headerTitle.implicitHeight, refreshBtn.implicitHeight)

            Column {
                id: headerTitle
                anchors.left: parent.left
                anchors.right: refreshBtn.left
                anchors.rightMargin: 8 * root.s
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2 * root.s

                Row {
                    spacing: 7 * root.s
                    AntigravityIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16 * root.s
                        height: 16 * root.s
                        color: Theme.accent
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Antigravity CLI"
                        color: Theme.bright
                        font.family: Theme.mono
                        font.pixelSize: 14 * root.s
                        font.weight: Font.Bold
                    }
                }
                Text {
                    text: root.refreshing
                        ? "Refreshing via agy usage\u2026"
                        : (root.loaded
                            ? ("5h quota" + (root.updatedText ? " \u00B7 updated " + root.updatedText : "") + (root.fresh ? "" : " (stale)"))
                            : "Loading quota\u2026")
                    color: (!root.fresh && root.loaded) ? Theme.gold : Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                }
            }

            Rectangle {
                id: refreshBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: refreshLabel.implicitWidth + 16 * root.s
                implicitHeight: refreshLabel.implicitHeight + 10 * root.s
                radius: 6 * root.s
                color: refreshArea.pressed
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.30)
                    : (refreshArea.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : Theme.tileBg)
                border.width: 1
                border.color: Theme.hair

                Text {
                    id: refreshLabel
                    anchors.centerIn: parent
                    text: root.refreshing ? "\u2026" : "Refresh"
                    color: Theme.bright
                    font.family: Theme.mono
                    font.pixelSize: 11 * root.s
                }

                MouseArea {
                    id: refreshArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.service) root.service.refresh()
                }
            }
        }

        // Error banner if last poll failed
        Rectangle {
            visible: root.errorText.length > 0
            width: parent.width
            implicitHeight: errText.implicitHeight + 12 * root.s
            radius: 6 * root.s
            color: Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.14)
            border.width: 1
            border.color: Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.40)

            Text {
                id: errText
                x: 8 * root.s
                y: 6 * root.s
                width: parent.width - 16 * root.s
                text: root.errorText
                color: Theme.sun
                font.family: Theme.mono
                font.pixelSize: 10 * root.s
                wrapMode: Text.Wrap
            }
        }

        // Gemini card
        QuotaCard {
            title: "Gemini"
            subtitle: root.service ? root.service.geminiModels : ""
            hasData: root.service ? root.service.geminiHas : false
            rem5h: root.service ? root.service.gemini5hRem : 0
            used5h: root.service ? root.service.gemini5hUsed : 0
            reset5hEpoch: root.service ? root.service.gemini5hResetEpoch : 0
            hasWeekly: root.service ? root.service.geminiWeeklyHas : false
            remWeekly: root.service ? root.service.geminiWeeklyRem : 0
            usedWeekly: root.service ? root.service.geminiWeeklyUsed : 0
            resetWeeklyEpoch: root.service ? root.service.geminiWeeklyResetEpoch : 0
        }

        // Opus (Claude & GPT) card
        QuotaCard {
            title: "Opus"
            subtitle: root.service ? root.service.opusModels : ""
            hasData: root.service ? root.service.opusHas : false
            rem5h: root.service ? root.service.opus5hRem : 0
            used5h: root.service ? root.service.opus5hUsed : 0
            reset5hEpoch: root.service ? root.service.opus5hResetEpoch : 0
            hasWeekly: root.service ? root.service.opusWeeklyHas : false
            remWeekly: root.service ? root.service.opusWeeklyRem : 0
            usedWeekly: root.service ? root.service.opusWeeklyUsed : 0
            resetWeeklyEpoch: root.service ? root.service.opusWeeklyResetEpoch : 0
        }
    }
}
