<div align="center">

# ryoku-dotfiles

Конфигурация рабочего стола **Ryoku** (Arch Linux + Hyprland + Quickshell) для быстрого переноса системы на другую машину.

![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-58E1FF?style=flat-square&logo=wayland&logoColor=black)
![Quickshell](https://img.shields.io/badge/Quickshell-QS_Bar-26233a?style=flat-square)
![Theme](https://img.shields.io/badge/Theme-Rose_Pine-eb6f92?style=flat-square)

<br>

![Desktop](screenshots/desktop.png)

</div>

## Скриншоты

| Рабочий процесс (Neovim + Fastfetch) | Ryoku Hub (Window Manager) | Панель Controls |
| :---: | :---: | :---: |
| ![Workspace](screenshots/workspace.png) | ![Ryoku Hub](screenshots/hub.png) | ![Controls](screenshots/controls.png) |

## Что входит в сборку

| Компонент | Описание | Путь в репозитории |
| :--- | :--- | :--- |
| **Ryoku & QS Bar** | Настройки оболочки, бара, дока, тем, лаунчера, виджетов и обоев | `config/ryoku/` |
| **Оверлей (`user_edits`)** | Форки `fish/config.fish`, `qt6ct/qt6ct.conf`, `hypr/{settings,settings_window,rebinds}.lua` | `config/ryoku/user_edits/` |
| **Hyprland override** | VRR, игровой профиль, `SUPER + SHIFT + Q`, правила для Steam/Proton | `config/overrides/hypr/user.lua` |
| **Терминал и утилиты** | `fastfetch`, `ghostty`, `starship`, `nvim` (LazyVim) | `config/overrides/` |
| **Плагины QS Bar** | `agy-usage`, `happ-vpn`, `local-llm` | `plugins/` |
| **Ассеты** | Курсор `Bibata-Modern-Ice-GTA5`, обои `wallhaven-qrop2l.jpg`, палитра `wallhaven-d8v76owebp` | `assets/` |
| **Железо** *(опц.)* | `monitors_user.lua` (4K `DP-1` + `TABLET`) и `lighting.json` (OpenRGB) | `hardware/` |
| **Пакеты** *(опц.)* | Списки `pkglist-repo.txt` (Arch) и `pkglist-aur.txt` (AUR) | `packages/` |

## Быстрая установка на новой машине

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

> Перед перезаписью `./install.sh` создаёт резервную копию существующих файлов в `~/.backup-ryoku-<дата-время>/`.
>
> В `~/.config/hypr/user.lua` есть переменные окружения для NVIDIA (`__GL_*`, `PROTON_ENABLE_NVAPI`). Если на другой машине стоит GPU от AMD или Intel, отредактируйте этот файл после установки.

## Безопасность и приватность

- В репозитории **нет** API-ключей, паролей, токенов, приватных ключей, VPN URI, кэшей, `.lock`-файлов, истории буфера обмена и `screentime.json`.
- Абсолютные пути домашней директории обезличены (`__HOME__` в `stage-editor.json`, `$HOME` в `fish/config.fish`, `Path.home()` в `plugins/local-llm/bin/llm-ctl`).
- На скриншоте панели Controls скрыто имя домашней Wi-Fi сети.
- Скрипт `./sync.sh` автоматически запускает сканер секретов и завершается с ошибкой, если найдёт потенциальный ключ, пароль, приватный ключ или жёсткий путь `/home/...`.

## Синхронизация изменений

```bash
./sync.sh
git add -A && git commit -m "Update ryoku config" && git push
```
