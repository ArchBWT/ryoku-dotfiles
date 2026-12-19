#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="$HOME"
BACKUP_DIR="$HOME_DIR/.backup-ryoku-$(date +%Y%m%d-%H%M%S)"
BACKUP_CREATED=0

WITH_HARDWARE=0
WITH_PACKAGES=0
SKIP_PLUGINS=0
SKIP_SEEDS=0
NO_RELOAD=0
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Restores this Ryoku desktop configuration into $HOME with timestamped backups.

Options:
  --with-hardware   Also restore hardware/hypr/monitors_user.lua and hardware/ryoku/lighting.json
  --with-packages   Install packages from packages/pkglist-repo.txt (pacman) and pkglist-aur.txt (yay)
  --skip-plugins    Skip installing custom QS Bar plugins (agy-usage, happ-vpn, local-llm)
  --skip-seeds      Skip restoring fastfetch, ghostty, starship, and nvim configs
  --no-reload       Copy files only without running ryoku materialize/reload/ryogami
  --dry-run         Print actions without modifying $HOME
  -h, --help        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --with-hardware) WITH_HARDWARE=1 ;;
    --with-packages) WITH_PACKAGES=1 ;;
    --skip-plugins)  SKIP_PLUGINS=1 ;;
    --skip-seeds)    SKIP_SEEDS=1 ;;
    --no-reload)     NO_RELOAD=1 ;;
    --dry-run)       DRY_RUN=1 ;;
    -h|--help)       usage; exit 0 ;;
    *)
      printf '[install] unknown option: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

log() {
  printf '[install] %s\n' "$*"
}

warn() {
  printf '[install] WARN: %s\n' "$*" >&2
}

run_cmd() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] $*"
  else
    "$@"
  fi
}

backup_path() {
  local target="$1"
  if [[ ! -e "$target" && ! -L "$target" ]]; then
    return 0
  fi
  local rel="${target#"$HOME_DIR"/}"
  local dest="$BACKUP_DIR/$rel"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] backup $target -> $dest"
    return 0
  fi
  if [[ "$BACKUP_CREATED" -eq 0 ]]; then
    mkdir -p "$BACKUP_DIR"
    BACKUP_CREATED=1
  fi
  mkdir -p "$(dirname "$dest")"
  cp -a "$target" "$dest"
}

restore_file() {
  local src="$1"
  local dst="$2"
  if [[ ! -f "$src" ]]; then
    warn "source file missing, skipping: $src"
    return 0
  fi
  backup_path "$dst"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] copy $src -> $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
  log "restored file: ${dst#"$HOME_DIR"/}"
}

restore_dir() {
  local src="$1"
  local dst="$2"
  if [[ ! -d "$src" ]]; then
    warn "source dir missing, skipping: $src"
    return 0
  fi
  backup_path "$dst"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] copy dir $src -> $dst"
    return 0
  fi
  rm -rf "$dst"
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
  log "restored dir: ${dst#"$HOME_DIR"/}"
}

substitute_home() {
  local file="$1"
  local token="$2"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] replace $token -> $HOME_DIR in $file"
    return 0
  fi
  if [[ ! -f "$file" ]]; then
    return 0
  fi
  python3 - "$file" "$token" "$HOME_DIR" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
token = sys.argv[2]
home = sys.argv[3]
text = path.read_text(encoding="utf-8")
updated = text.replace(token, home)
if updated != text:
    path.write_text(updated, encoding="utf-8")
PY
}

# 1. Check Ryoku availability
HAS_RYOKU=0
if command -v ryoku >/dev/null 2>&1; then
  HAS_RYOKU=1
else
  warn "ryoku command not found in PATH."
  warn "Install Ryoku desktop first on the target machine before applying this configuration."
  if [[ "$DRY_RUN" -eq 0 ]]; then
    exit 1
  fi
fi

log "restoring from $REPO_DIR into $HOME_DIR (dry-run=$DRY_RUN)"

# 2. Backup existing ~/.config/ryoku once before writing into it
if [[ -d "$HOME_DIR/.config/ryoku" ]]; then
  backup_path "$HOME_DIR/.config/ryoku"
fi

# 3. Restore config/ryoku/ files and user_edits/
if [[ -d "$REPO_DIR/config/ryoku" ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] restore Ryoku tool stores from $REPO_DIR/config/ryoku/ -> $HOME_DIR/.config/ryoku/"
  else
    mkdir -p "$HOME_DIR/.config/ryoku"
  fi

  for f in "$REPO_DIR/config/ryoku/"*; do
    [[ -f "$f" ]] || continue
    base="$(basename "$f")"
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log "[dry-run] copy $f -> $HOME_DIR/.config/ryoku/$base"
    else
      cp -a "$f" "$HOME_DIR/.config/ryoku/$base"
    fi
  done

  if [[ -f "$REPO_DIR/config/ryoku/stage/stage-editor.json" ]]; then
    dst_stage="$HOME_DIR/.config/ryoku/stage/stage-editor.json"
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log "[dry-run] copy $REPO_DIR/config/ryoku/stage/stage-editor.json -> $dst_stage"
      substitute_home "$dst_stage" "__HOME__"
    else
      mkdir -p "$(dirname "$dst_stage")"
      cp -a "$REPO_DIR/config/ryoku/stage/stage-editor.json" "$dst_stage"
      substitute_home "$dst_stage" "__HOME__"
      log "restored file: .config/ryoku/stage/stage-editor.json"
    fi
  fi

  if [[ -d "$REPO_DIR/config/ryoku/user_edits" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log "[dry-run] copy dir $REPO_DIR/config/ryoku/user_edits -> $HOME_DIR/.config/ryoku/user_edits"
    else
      rm -rf "$HOME_DIR/.config/ryoku/user_edits"
      cp -a "$REPO_DIR/config/ryoku/user_edits" "$HOME_DIR/.config/ryoku/user_edits"
      log "restored dir: .config/ryoku/user_edits"
    fi
  fi
fi

# 4. Restore Hyprland user override
restore_file "$REPO_DIR/config/overrides/hypr/user.lua" "$HOME_DIR/.config/hypr/user.lua"

# 5. Restore customized seeds (unless --skip-seeds)
if [[ "$SKIP_SEEDS" -eq 0 ]]; then
  restore_file "$REPO_DIR/config/overrides/fastfetch/config.jsonc" "$HOME_DIR/.config/fastfetch/config.jsonc"
  restore_file "$REPO_DIR/config/overrides/ghostty/config" "$HOME_DIR/.config/ghostty/config"
  restore_file "$REPO_DIR/config/overrides/starship.toml" "$HOME_DIR/.config/starship.toml"
  restore_dir "$REPO_DIR/config/overrides/nvim" "$HOME_DIR/.config/nvim"
else
  log "skipping seed configs (--skip-seeds)"
fi

# 6. Restore custom QS Bar plugins (unless --skip-plugins)
if [[ "$SKIP_PLUGINS" -eq 0 ]]; then
  for p in agy-usage happ-vpn local-llm; do
    if [[ -d "$REPO_DIR/plugins/$p" ]]; then
      dst_plugin="$HOME_DIR/.local/share/ryoku/plugins/$p"
      restore_dir "$REPO_DIR/plugins/$p" "$dst_plugin"
      if [[ "$DRY_RUN" -eq 0 && -d "$dst_plugin/bin" ]]; then
        find "$dst_plugin/bin" -maxdepth 1 -type f -exec chmod +x {} +
      fi
      if [[ "$DRY_RUN" -eq 0 && "$HAS_RYOKU" -eq 1 ]]; then
        if ! ryoku plugin validate "$dst_plugin"; then
          warn "plugin validation reported issues for $p (runtime dependency may not be installed yet)"
        fi
      elif [[ "$DRY_RUN" -eq 1 ]]; then
        log "[dry-run] ryoku plugin validate $dst_plugin"
      fi
    fi
  done
else
  log "skipping custom plugins (--skip-plugins)"
fi

# 7. Restore visual assets
restore_dir "$REPO_DIR/assets/icons/Bibata-Modern-Ice-GTA5" "$HOME_DIR/.local/share/icons/Bibata-Modern-Ice-GTA5"
restore_file "$REPO_DIR/assets/wallpapers/wallhaven-qrop2l.jpg" "$HOME_DIR/Pictures/Wallpapers/wallhaven-qrop2l.jpg"
restore_dir "$REPO_DIR/assets/themes/wallhaven-d8v76owebp" "$HOME_DIR/.local/share/ryoku/themes/wallhaven-d8v76owebp"

# 8. Optional hardware configs (--with-hardware)
if [[ "$WITH_HARDWARE" -eq 1 ]]; then
  restore_file "$REPO_DIR/hardware/hypr/monitors_user.lua" "$HOME_DIR/.config/hypr/monitors_user.lua"
  restore_file "$REPO_DIR/hardware/ryoku/lighting.json" "$HOME_DIR/.config/ryoku/lighting.json"
else
  log "skipping hardware-specific files (use --with-hardware to restore monitors_user.lua and lighting.json)"
fi

# 9. Optional packages (--with-packages)
if [[ "$WITH_PACKAGES" -eq 1 ]]; then
  if [[ -f "$REPO_DIR/packages/pkglist-repo.txt" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log "[dry-run] sudo pacman -S --needed - < $REPO_DIR/packages/pkglist-repo.txt"
    elif command -v pacman >/dev/null 2>&1; then
      sudo pacman -S --needed - < "$REPO_DIR/packages/pkglist-repo.txt"
    else
      warn "pacman not found; cannot install repo packages"
    fi
  fi
  if [[ -f "$REPO_DIR/packages/pkglist-aur.txt" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      log "[dry-run] yay -S --needed - < $REPO_DIR/packages/pkglist-aur.txt"
    elif command -v yay >/dev/null 2>&1; then
      yay -S --needed - < "$REPO_DIR/packages/pkglist-aur.txt"
    else
      warn "yay not found; install AUR packages manually with: yay -S --needed - < $REPO_DIR/packages/pkglist-aur.txt"
    fi
  fi
else
  log "skipping package installation (use --with-packages to install Arch/AUR packages)"
fi

# 10. Materialize and reload Ryoku
if [[ "$NO_RELOAD" -eq 0 && "$DRY_RUN" -eq 0 && "$HAS_RYOKU" -eq 1 ]]; then
  log "applying Ryoku overlay and reloading desktop..."
  ryoku materialize || warn "ryoku materialize returned non-zero"
  if [[ -f "$HOME_DIR/Pictures/Wallpapers/wallhaven-qrop2l.jpg" ]] && command -v ryogami >/dev/null 2>&1; then
    ryogami wallpaper set "$HOME_DIR/Pictures/Wallpapers/wallhaven-qrop2l.jpg" || true
  fi
  if command -v ryoku-idle >/dev/null 2>&1; then
    ryoku-idle apply || true
  fi
  ryoku reload || true
  ryoku wm act config.reload || true
  ryoku doctor --check || true
elif [[ "$DRY_RUN" -eq 1 && "$NO_RELOAD" -eq 0 ]]; then
  log "[dry-run] ryoku materialize"
  log "[dry-run] ryogami wallpaper set $HOME_DIR/Pictures/Wallpapers/wallhaven-qrop2l.jpg"
  log "[dry-run] ryoku-idle apply"
  log "[dry-run] ryoku reload"
  log "[dry-run] ryoku wm act config.reload"
  log "[dry-run] ryoku doctor --check"
else
  log "skipping reload (--no-reload)"
fi

# 11. Summary
echo
log "done."
if [[ "$BACKUP_CREATED" -eq 1 ]]; then
  log "previous files backed up to: $BACKUP_DIR"
fi
if [[ "$WITH_HARDWARE" -eq 0 ]]; then
  log "note: hardware configs were skipped. Pass --with-hardware on the same monitor/RGB setup."
fi
if [[ "$WITH_PACKAGES" -eq 0 ]]; then
  log "note: packages were skipped. Pass --with-packages to install Arch/AUR package lists."
fi
log "note: ~/.config/hypr/user.lua contains NVIDIA-specific environment variables (__GL_*, PROTON_ENABLE_NVAPI). Edit it if the target machine uses AMD/Intel GPU."
