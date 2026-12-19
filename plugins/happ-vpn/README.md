# Happ VPN

A QS Bar plugin for Ryoku that adds a Happ VPN button on the top bar with a quick-access panel for **USA**, **Нидерланды (Netherlands)**, and the **Singularity VPN** server list.

## What it runs

- `bin/happ-ctl` (Python 3 script) invokes `busctl --user` to inspect Happ's `org.kde.StatusNotifierItem` and `com.canonical.dbusmenu` tray menu, and sends explicit menu click events when the user clicks a button inside the panel.
- Invokes `happ` (detached) only when the user explicitly clicks **Запустить Happ** while Happ is not running.

## What it reads

- Session D-Bus: `org.kde.StatusNotifierWatcher` (`RegisteredStatusNotifierItems`), Happ's `org.kde.StatusNotifierItem`, and Happ's `/MenuBar` (`com.canonical.dbusmenu`).
- `~/.config/Happ.conf` (read-only): `lastSubscription` and `lastServerName`.
- `~/.local/share/Happ/logs/subscription_log.txt` (read-only): subscription names and server counts (subscription URLs are never read or emitted).

## What it writes

- Nothing directly on disk. Plugin settings are managed by Ryoku via `pluginApi.saveSetting`.

## Capabilities

- Privileged commands: none.
- Network hosts: none (all control goes through the local user D-Bus session to the running Happ desktop client).
