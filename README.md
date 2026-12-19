# ryoku-dotfiles

Резервная копия конфигурации рабочего стола **Ryoku** (Arch Linux + Hyprland + Quickshell) для быстрого переноса системы на другую машину.

## Что сохранено

- **`config/ryoku/`** — основные настройки Ryoku (`shell.json`, `desktop.json`, `theme.json`, `launcher.json`, `ryogami.json`, `plugins.json`, `matugen.json`, `widgets.json`, `stage.json`, `stage/stage-editor.json`, `visualizer.json`, `brand.json`, `equalizer.json`, `hub.toml`, `hypridle.conf`, `performance.json`, `power.json`, `power-profile.json`, `ryoshot.json`, `ryovm.json`, `stash.json`, `keyring.json`).
  - Включает раскладку QS Bar и Dock, тему (`Rose Pine` / `mono`), настройки лаунчера, обоев, горячих клавиш и оверлей **`config/ryoku/user_edits/`** (`fish/config.fish`, `qt6ct/qt6ct.conf`, `hypr/settings.lua`, `hypr/settings_window.lua`, `hypr/rebinds.lua`).
- **`config/overrides/`** — пользовательские оверрайды и изменённые seed-конфиги:
  - `hypr/user.lua` (VRR, игровой профиль, `SUPER + SHIFT + Q`, правила для Steam/Proton)
  - `fastfetch/config.jsonc`
  - `ghostty/config`
  - `starship.toml`
  - `nvim/` (LazyVim)
- **`plugins/`** — кастомные плагины для QS Bar:
  - `agy-usage` (квоты Antigravity CLI)
  - `happ-vpn` (быстрое переключение серверов Happ VPN)
  - `local-llm` (статус и управление локальной `llama.cpp`)
- **`assets/`** — визуальные ассеты:
  - курсор `Bibata-Modern-Ice-GTA5`
  - активные обои `wallhaven-qrop2l.jpg`
  - сохранённая палитра `themes/wallhaven-d8v76owebp`

### Опционально (не применяются без флага)

- **`hardware/`** (`--with-hardware`) — настройки под конкретное железо:
  - `hypr/monitors_user.lua` (4K `DP-1` + виртуальный монитор `TABLET`)
  - `ryoku/lighting.json` (подсветка OpenRGB)
- **`packages/`** (`--with-packages`) — списки установленных пакетов:
  - `pkglist-repo.txt` (официальные репозитории Arch)
  - `pkglist-aur.txt` (AUR)

### Что намеренно исключено

- Кэши, `.lock`-файлы, `monitors-applied.json`, `rices/.previous`, `rices/.baseline`, `rices/.active`, `stage-editor.json.malformed-*`, `rashin.json`
- История буфера обмена, `screentime.json`, `weather-cache.json`, токены и приватные ключи

## Восстановление на новой машине

Сначала установите базовую систему **Ryoku**, затем выполните:

```bash
git clone https://github.com/ArchBWT/ryoku-dotfiles.git
cd ryoku-dotfiles
./install.sh
```

С установкой пакетов и конфигов мониторов/подсветки:

```bash
./install.sh --with-packages --with-hardware
```

Доступные флаги `./install.sh`:

- `--with-hardware` — восстановить `monitors_user.lua` и `lighting.json`
- `--with-packages` — установить пакеты из `packages/` (`pacman` и `yay`)
- `--skip-plugins` — не устанавливать кастомные плагины QS Bar
- `--skip-seeds` — не перезаписывать `fastfetch`, `ghostty`, `starship`, `nvim`
- `--no-reload` — только скопировать файлы, без `ryoku materialize` / `reload`
- `--dry-run` — показать действия без изменения `$HOME`

> Перед перезаписью `./install.sh` автоматически создаёт резервную копию существующих файлов в `~/.backup-ryoku-<дата-время>/`.
>
> В `~/.config/hypr/user.lua` есть переменные окружения для NVIDIA (`__GL_*`, `PROTON_ENABLE_NVAPI`). Если на другой машине стоит GPU от AMD или Intel, отредактируйте этот файл после установки.

## Обновление репозитория после изменений

```bash
./sync.sh
git add -A && git commit -m "Update ryoku config" && git push
```
