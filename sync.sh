#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="$HOME"

log() {
  printf '[sync] %s\n' "$*"
}

copy_file() {
  local src="$1"
  local dst="$2"
  if [[ -f "$src" ]]; then
    mkdir -p "$(dirname "$dst")"
    cp -a "$src" "$dst"
    log "copied file: ${dst#"$REPO_DIR"/}"
  else
    log "skip missing file: $src"
  fi
}

copy_dir_clean() {
  local src="$1"
  local dst="$2"
  if [[ ! -d "$src" ]]; then
    log "skip missing dir: $src"
    return 0
  fi
  rm -rf "$dst"
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
  # Remove nested git repos, lockfiles, python caches, and temp/malformed files.
  find "$dst" \( \
    -name '.git' -o \
    -name '__pycache__' -o \
    -name '*.lock' -o \
    -name '.ryostore-lock-*' -o \
    -name '*.pyc' -o \
    -name '*.bak' -o \
    -name '*.malformed-*' -o \
    -name '.DS_Store' \
  \) -prune -exec rm -rf {} +
  log "copied dir: ${dst#"$REPO_DIR"/}"
}

replace_literal() {
  local file="$1"
  local old="$2"
  local new="$3"
  if [[ ! -f "$file" ]]; then
    return 0
  fi
  python3 - "$file" "$old" "$new" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
old = sys.argv[2]
new = sys.argv[3]
text = path.read_text(encoding="utf-8")
updated = text.replace(old, new)
if updated != text:
    path.write_text(updated, encoding="utf-8")
PY
}

log "exporting Ryoku configuration from $HOME_DIR to $REPO_DIR"

# 1. Portable Ryoku tool stores (~/.config/ryoku/)
RYOKU_FILES=(
  brand.json
  desktop.json
  equalizer.json
  hub.toml
  hypridle.conf
  keyring.json
  launcher.json
  matugen.json
  performance.json
  plugins.json
  power-profile.json
  power.json
  ryogami.json
  ryoshot.json
  ryovm.json
  shell.json
  stage.json
  stash.json
  theme.json
  visualizer.json
  widgets.json
)

rm -rf "$REPO_DIR/config/ryoku"
mkdir -p "$REPO_DIR/config/ryoku"

for f in "${RYOKU_FILES[@]}"; do
  copy_file "$HOME_DIR/.config/ryoku/$f" "$REPO_DIR/config/ryoku/$f"
done

# Stage editor config (replace literal $HOME with __HOME__ for portability)
if [[ -f "$HOME_DIR/.config/ryoku/stage/stage-editor.json" ]]; then
  copy_file "$HOME_DIR/.config/ryoku/stage/stage-editor.json" "$REPO_DIR/config/ryoku/stage/stage-editor.json"
  replace_literal "$REPO_DIR/config/ryoku/stage/stage-editor.json" "$HOME_DIR" "__HOME__"
fi

# 2. User overlay forks (~/.config/ryoku/user_edits/)
copy_dir_clean "$HOME_DIR/.config/ryoku/user_edits" "$REPO_DIR/config/ryoku/user_edits"
if [[ -f "$REPO_DIR/config/ryoku/user_edits/fish/config.fish" ]]; then
  replace_literal "$REPO_DIR/config/ryoku/user_edits/fish/config.fish" "$HOME_DIR" "\$HOME"
fi

# 3. User overrides and customized seeds
rm -rf "$REPO_DIR/config/overrides"
copy_file "$HOME_DIR/.config/hypr/user.lua" "$REPO_DIR/config/overrides/hypr/user.lua"
copy_file "$HOME_DIR/.config/fastfetch/config.jsonc" "$REPO_DIR/config/overrides/fastfetch/config.jsonc"
copy_file "$HOME_DIR/.config/ghostty/config" "$REPO_DIR/config/overrides/ghostty/config"
copy_file "$HOME_DIR/.config/starship.toml" "$REPO_DIR/config/overrides/starship.toml"
copy_dir_clean "$HOME_DIR/.config/nvim" "$REPO_DIR/config/overrides/nvim"
# Remove stale absolute symlink if it points into the old omarchy path under $HOME
if [[ -L "$REPO_DIR/config/overrides/nvim/lua/plugins/theme.lua" ]]; then
  link_target="$(readlink "$REPO_DIR/config/overrides/nvim/lua/plugins/theme.lua" || true)"
  if [[ "$link_target" == "$HOME_DIR/"* || "$link_target" == "/home/smith/"* ]]; then
    rm -f "$REPO_DIR/config/overrides/nvim/lua/plugins/theme.lua"
    log "removed non-portable symlink: config/overrides/nvim/lua/plugins/theme.lua"
  fi
fi

# 4. Custom QS Bar plugins
rm -rf "$REPO_DIR/plugins"
PLUGINS=(agy-usage happ-vpn local-llm)
for p in "${PLUGINS[@]}"; do
  copy_dir_clean "$HOME_DIR/.local/share/ryoku/plugins/$p" "$REPO_DIR/plugins/$p"
  if [[ -d "$REPO_DIR/plugins/$p/bin" ]]; then
    find "$REPO_DIR/plugins/$p/bin" -maxdepth 1 -type f -exec chmod +x {} +
  fi
done

# Make local-llm helper and docs username-agnostic
LLM_CTL="$REPO_DIR/plugins/local-llm/bin/llm-ctl"
if [[ -f "$LLM_CTL" ]]; then
  replace_literal "$LLM_CTL" "Path(\"${HOME_DIR}/llm/.running.json\")" "Path.home() / \"llm\" / \".running.json\""
  replace_literal "$LLM_CTL" "Path(\"/home/smith/llm/.running.json\")" "Path.home() / \"llm\" / \".running.json\""
  replace_literal "$LLM_CTL" "${HOME_DIR}/llm/.running.json" "~/llm/.running.json"
  replace_literal "$LLM_CTL" "/home/smith/llm/.running.json" "~/llm/.running.json"
  chmod +x "$LLM_CTL"
fi
LLM_README="$REPO_DIR/plugins/local-llm/README.md"
if [[ -f "$LLM_README" ]]; then
  replace_literal "$LLM_README" "${HOME_DIR}/llm/" "~/llm/"
  replace_literal "$LLM_README" "/home/smith/llm/" "~/llm/"
fi

# 5. Visual assets
rm -rf "$REPO_DIR/assets"
copy_dir_clean "$HOME_DIR/.local/share/icons/Bibata-Modern-Ice-GTA5" "$REPO_DIR/assets/icons/Bibata-Modern-Ice-GTA5"
copy_file "$HOME_DIR/Pictures/Wallpapers/wallhaven-qrop2l.jpg" "$REPO_DIR/assets/wallpapers/wallhaven-qrop2l.jpg"
copy_dir_clean "$HOME_DIR/.local/share/ryoku/themes/wallhaven-d8v76owebp" "$REPO_DIR/assets/themes/wallhaven-d8v76owebp"

# 6. Hardware/machine-specific configs (opt-in on restore)
rm -rf "$REPO_DIR/hardware"
copy_file "$HOME_DIR/.config/hypr/monitors_user.lua" "$REPO_DIR/hardware/hypr/monitors_user.lua"
copy_file "$HOME_DIR/.config/ryoku/lighting.json" "$REPO_DIR/hardware/ryoku/lighting.json"

# 7. Package lists
mkdir -p "$REPO_DIR/packages"
if command -v pacman >/dev/null 2>&1; then
  pacman -Qqen | sort > "$REPO_DIR/packages/pkglist-repo.txt"
  pacman -Qqem | sort > "$REPO_DIR/packages/pkglist-aur.txt"
  log "exported packages: $(wc -l < "$REPO_DIR/packages/pkglist-repo.txt") repo, $(wc -l < "$REPO_DIR/packages/pkglist-aur.txt") AUR"
else
  log "skip package lists: pacman not found"
fi

# 8. Summary
log "done. repository size: $(du -sh "$REPO_DIR" | cut -f1)"
if git -C "$REPO_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git -C "$REPO_DIR" status --short
fi
