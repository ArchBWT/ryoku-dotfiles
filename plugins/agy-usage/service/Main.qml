pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// service/Main.qml polls `bin/agy-usage` (which wraps `agy usage --json`) and
// exposes the 5-hour and weekly quota limits for Gemini and Opus to both
// content/Widget.qml and content/Panel.qml via pluginApi.mainInstance.
Item {
    id: svc

    property var pluginApi
    readonly property var settings: pluginApi ? pluginApi.pluginSettings : null

    // User settings (always behind defaults per R5).
    readonly property string displayMode: (settings && settings.displayMode) ? String(settings.displayMode) : "remaining"
    readonly property int pollMinutes: {
        var m = (settings && settings.pollMinutes !== undefined) ? Number(settings.pollMinutes) : 5;
        return Math.max(1, Math.min(60, isNaN(m) ? 5 : Math.round(m)));
    }
    readonly property bool showCountdown: (settings && settings.showCountdown !== undefined) ? Boolean(settings.showCountdown) : false
    readonly property string iconTone: (settings && settings.iconTone) ? String(settings.iconTone) : "accent"

    // Live state
    property bool loaded: false
    property bool fresh: false
    property bool refreshing: false
    property string errorText: ""
    property int fetchedAt: 0
    property int nowEpoch: Math.floor(Date.now() / 1000)

    // Gemini limits
    property bool geminiHas: false
    property string geminiName: "Gemini"
    property string geminiModels: ""
    property int gemini5hRem: 0
    property int gemini5hUsed: 0
    property int gemini5hResetEpoch: 0
    property bool geminiWeeklyHas: false
    property int geminiWeeklyRem: 0
    property int geminiWeeklyUsed: 0
    property int geminiWeeklyResetEpoch: 0

    // Opus (Claude & GPT) limits
    property bool opusHas: false
    property string opusName: "Opus"
    property string opusModels: ""
    property int opus5hRem: 0
    property int opus5hUsed: 0
    property int opus5hResetEpoch: 0
    property bool opusWeeklyHas: false
    property int opusWeeklyRem: 0
    property int opusWeeklyUsed: 0
    property int opusWeeklyResetEpoch: 0

    property bool _initialFetched: false

    // Helper: pick displayed percentage according to displayMode.
    function pctFor(rem, used) {
        return displayMode === "used" ? used : rem;
    }

    // Helper: severity level ("ok" | "warn" | "low") based on remaining %.
    function severityFor(rem) {
        if (rem <= 15) return "low";
        if (rem <= 35) return "warn";
        return "ok";
    }

    // Helper: compact human countdown from a Unix epoch timestamp.
    function formatReset(epoch) {
        if (!epoch || epoch <= 0)
            return "";
        var diff = epoch - svc.nowEpoch;
        if (diff <= 0)
            return "now";
        var mins = Math.floor(diff / 60);
        var days = Math.floor(mins / 1440);
        var hours = Math.floor((mins % 1440) / 60);
        var remMins = mins % 60;
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + remMins + "m";
        return Math.max(1, remMins) + "m";
    }

    function formatAgo(epoch) {
        if (!epoch || epoch <= 0)
            return "";
        var diff = Math.max(0, svc.nowEpoch - epoch);
        if (diff < 60)
            return "just now";
        var mins = Math.floor(diff / 60);
        if (mins < 60)
            return mins + "m ago";
        var hours = Math.floor(mins / 60);
        return hours + "h ago";
    }

    function refresh() {
        if (!svc.pluginApi || !svc.pluginApi.pluginDir)
            return;
        if (fetchProc.running)
            return;
        svc.refreshing = true;
        fetchProc.command = [svc.pluginApi.pluginDir + "/bin/agy-usage"];
        fetchProc.running = true;
    }

    function _applyPayload(raw) {
        var text = String(raw || "").trim();
        if (!text) {
            svc.fresh = false;
            svc.errorText = "empty response from agy-usage";
            return;
        }
        try {
            var data = JSON.parse(text);
            if (!data || !data.ok) {
                svc.fresh = false;
                svc.errorText = (data && data.error) ? String(data.error) : "agy usage failed";
                return;
            }
            var g = data.gemini || {};
            var g5 = g.fiveHour || {};
            var gw = g.weekly || {};
            svc.geminiHas = Boolean(g5.has);
            svc.geminiName = g.name ? String(g.name) : "Gemini Models";
            svc.geminiModels = g.models ? String(g.models) : "";
            svc.gemini5hRem = Number(g5.remainingPct || 0);
            svc.gemini5hUsed = Number(g5.usedPct || 0);
            svc.gemini5hResetEpoch = Number(g5.resetEpoch || 0);
            svc.geminiWeeklyHas = Boolean(gw.has);
            svc.geminiWeeklyRem = Number(gw.remainingPct || 0);
            svc.geminiWeeklyUsed = Number(gw.usedPct || 0);
            svc.geminiWeeklyResetEpoch = Number(gw.resetEpoch || 0);

            var o = data.opus || {};
            var o5 = o.fiveHour || {};
            var ow = o.weekly || {};
            svc.opusHas = Boolean(o5.has);
            svc.opusName = o.name ? String(o.name) : "Claude and GPT models";
            svc.opusModels = o.models ? String(o.models) : "";
            svc.opus5hRem = Number(o5.remainingPct || 0);
            svc.opus5hUsed = Number(o5.usedPct || 0);
            svc.opus5hResetEpoch = Number(o5.resetEpoch || 0);
            svc.opusWeeklyHas = Boolean(ow.has);
            svc.opusWeeklyRem = Number(ow.remainingPct || 0);
            svc.opusWeeklyUsed = Number(ow.usedPct || 0);
            svc.opusWeeklyResetEpoch = Number(ow.resetEpoch || 0);

            svc.fetchedAt = Number(data.fetchedAt || Math.floor(Date.now() / 1000));
            svc.nowEpoch = Math.floor(Date.now() / 1000);
            svc.loaded = true;
            svc.fresh = true;
            svc.errorText = "";
        } catch (e) {
            svc.fresh = false;
            svc.errorText = "parse error: " + String(e);
        }
    }

    onPluginApiChanged: {
        if (svc.pluginApi && !svc._initialFetched) {
            svc._initialFetched = true;
            svc.refresh();
        }
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: {
                svc.refreshing = false;
                svc._applyPayload(this.text);
            }
        }
        onExited: function(code, status) {
            if (svc.refreshing)
                svc.refreshing = false;
        }
    }

    Timer {
        id: pollTimer
        interval: svc.pollMinutes * 60 * 1000
        running: svc.pluginApi !== null && svc.pluginApi !== undefined
        repeat: true
        onTriggered: svc.refresh()
    }

    // Keep countdown displays ticking every 30s without running agy.
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: svc.nowEpoch = Math.floor(Date.now() / 1000)
    }
}
