#!/usr/bin/env bash
# install-p10k.sh - Install and configure Powerlevel10k for zsh on macOS and Linux.
#
# What it does:
#   1. Installs zsh, git and curl if missing (Homebrew on macOS, the distro package manager on Linux).
#   2. Installs Powerlevel10k (Homebrew on macOS, git clone into ~/powerlevel10k otherwise).
#   3. Installs the recommended MesloLGS NF font.
#   4. Adds Powerlevel10k to ~/.zshrc inside marked blocks (re-running updates them, no duplicates).
#   5. Copies p10k.zsh from this folder to ~/.p10k.zsh if you don't have one yet.
#   6. Offers to make zsh your default shell.
#
# Usage: ./install-p10k.sh [--yes] [--no-fonts] [--no-chsh] [--uninstall]

set -euo pipefail

YES=0
FONTS=1
CHSH=1
UNINSTALL=0

usage() {
  cat <<'EOF'
Usage: install-p10k.sh [options]

  -y, --yes      Answer yes to all prompts (non-interactive)
      --no-fonts Skip installing the MesloLGS NF font
      --no-chsh  Don't offer to change the default shell to zsh
      --uninstall Remove the Powerlevel10k blocks this script added to ~/.zshrc
  -h, --help     Show this help
EOF
}

for arg in "$@"; do
  case "$arg" in
    -y|--yes) YES=1 ;;
    --no-fonts) FONTS=0 ;;
    --no-chsh) CHSH=0 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n\n' "$arg" >&2; usage >&2; exit 1 ;;
  esac
done

info()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32m  ✓\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()   { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

confirm() {
  [ "$YES" = 1 ] && return 0
  [ -t 0 ] || return 1
  printf '%s [y/N] ' "$1"
  read -r reply
  case "$reply" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

case "$(uname -s)" in
  Darwin) OS=macos ;;
  Linux)  OS=linux ;;
  *) die "Unsupported OS: $(uname -s). This script supports macOS and Linux." ;;
esac

# Resolve the real script location (npm/pnpm run it through a symlink in their bin directory).
SOURCE="${BASH_SOURCE[0]:-$0}"
while [ -L "$SOURCE" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  case "$SOURCE" in /*) ;; *) SOURCE="$LINK_DIR/$SOURCE" ;; esac
done
SCRIPT_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
P10K_GIT_DIR="$HOME/powerlevel10k"
FONT_BASE_URL="https://github.com/romkatv/powerlevel10k-media/raw/master"

TOP_BEGIN='# >>> p10k-setup: instant prompt >>>'
TOP_END='# <<< p10k-setup: instant prompt <<<'
BOT_BEGIN='# >>> p10k-setup: theme >>>'
BOT_END='# <<< p10k-setup: theme <<<'

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
fi

has() { command -v "$1" >/dev/null 2>&1; }

# Load Homebrew into PATH if it is installed but not on PATH yet.
if [ "$OS" = macos ] && ! has brew; then
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$b" ] && eval "$("$b" shellenv)" && break
  done
fi

linux_pkg_install() {
  if has apt-get; then
    $SUDO apt-get update -qq && $SUDO apt-get install -y "$@"
  elif has dnf; then
    $SUDO dnf install -y "$@"
  elif has yum; then
    $SUDO yum install -y "$@"
  elif has pacman; then
    $SUDO pacman -Sy --noconfirm --needed "$@"
  elif has zypper; then
    $SUDO zypper install -y "$@"
  elif has apk; then
    $SUDO apk add "$@"
  else
    die "No supported package manager found. Please install manually: $*"
  fi
}

ensure_deps() {
  info "Checking dependencies"
  local missing=""
  for cmd in zsh git curl; do
    has "$cmd" || missing="$missing $cmd"
  done
  if [ "$OS" = linux ] && [ "$FONTS" = 1 ] && ! has fc-cache; then
    missing="$missing fontconfig"
  fi

  if [ -z "$missing" ]; then
    ok "zsh, git and curl are installed"
    return
  fi

  info "Installing:$missing"
  if [ "$OS" = macos ]; then
    has brew || die "Missing:$missing. Install Homebrew first (https://brew.sh) or run: xcode-select --install"
    # shellcheck disable=SC2086
    brew install $missing
  else
    # shellcheck disable=SC2086
    linux_pkg_install $missing
  fi
}

install_p10k() {
  info "Installing Powerlevel10k"
  if [ "$OS" = macos ] && has brew; then
    if brew list powerlevel10k >/dev/null 2>&1; then
      ok "Already installed via Homebrew"
    else
      brew install powerlevel10k
    fi
    THEME_FILE="$(brew --prefix)/share/powerlevel10k/powerlevel10k.zsh-theme"
  else
    if [ -d "$P10K_GIT_DIR/.git" ]; then
      git -C "$P10K_GIT_DIR" pull --ff-only --quiet || warn "Could not update $P10K_GIT_DIR, using existing copy"
      ok "Already installed in $P10K_GIT_DIR"
    elif [ -e "$P10K_GIT_DIR" ]; then
      die "$P10K_GIT_DIR exists but is not a git checkout. Move it away and re-run."
    else
      git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_GIT_DIR"
    fi
    THEME_FILE="$P10K_GIT_DIR/powerlevel10k.zsh-theme"
  fi
  [ -f "$THEME_FILE" ] || die "Theme file not found at $THEME_FILE"
  ok "Theme: $THEME_FILE"
}

install_fonts() {
  [ "$FONTS" = 1 ] || return 0
  info "Installing MesloLGS NF font"
  local dir
  if [ "$OS" = macos ]; then
    dir="$HOME/Library/Fonts"
  else
    dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
  fi
  mkdir -p "$dir"

  local style file
  for style in "Regular" "Bold" "Italic" "Bold Italic"; do
    file="MesloLGS NF $style.ttf"
    if [ -f "$dir/$file" ]; then
      ok "$file (already installed)"
      continue
    fi
    if curl -fsSL -o "$dir/$file.tmp" "$FONT_BASE_URL/${file// /%20}"; then
      mv "$dir/$file.tmp" "$dir/$file"
      ok "$file"
    else
      rm -f "$dir/$file.tmp"
      warn "Failed to download $file"
    fi
  done

  if [ "$OS" = linux ] && has fc-cache; then
    fc-cache -f "$dir" >/dev/null 2>&1 || true
  fi
}

# Print ~/.zshrc with this script's blocks removed.
strip_blocks() {
  awk -v b1="$TOP_BEGIN" -v e1="$TOP_END" -v b2="$BOT_BEGIN" -v e2="$BOT_END" '
    $0 == b1 || $0 == b2 { skip = 1; next }
    $0 == e1 || $0 == e2 { skip = 0; next }
    skip { next }
    /^[[:space:]]*$/ { blanks = blanks $0 "\n"; next }   # hold blank lines...
    { printf "%s", blanks; blanks = ""; print }          # ...and drop them if trailing
  ' "$ZSHRC"
}

backup_zshrc() {
  local backup
  backup="$ZSHRC.p10k-backup.$(date +%Y%m%d%H%M%S)"
  cp "$ZSHRC" "$backup"
  ok "Backed up $ZSHRC to $backup"
}

configure_zshrc() {
  info "Configuring $ZSHRC"
  touch "$ZSHRC"

  local stripped
  stripped="$(mktemp)"
  strip_blocks > "$stripped"

  # Look for Powerlevel10k being loaded outside our blocks (manual setup or Oh My Zsh).
  if grep -vE '^[[:space:]]*#' "$stripped" \
      | grep -qE 'powerlevel10k\.zsh-theme|ZSH_THEME=["'\'']?powerlevel10k|p10k-instant-prompt'; then
    rm -f "$stripped"
    warn "$ZSHRC already loads Powerlevel10k outside this script's blocks; leaving it unchanged."
    warn "Remove those lines and re-run if you want this script to manage it."
    return
  fi

  backup_zshrc

  local new
  new="$(mktemp)"
  {
    printf '%s\n' "$TOP_BEGIN"
    cat <<'EOF'
# Enable Powerlevel10k instant prompt. Keep this near the top of ~/.zshrc.
# Code that may require console input must go above this block.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi
EOF
    printf '%s\n' "$TOP_END"
    cat "$stripped"
    printf '\n%s\n' "$BOT_BEGIN"
    printf 'source "%s"\n' "$THEME_FILE"
    printf '%s\n' '# To customize the prompt, run `p10k configure` or edit ~/.p10k.zsh.'
    printf '%s\n' '[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh'
    printf '%s\n' "$BOT_END"
  } > "$new"

  # Write in place (keeps symlinks managed by dotfile tools intact).
  cat "$new" > "$ZSHRC"
  rm -f "$new" "$stripped"
  ok "Added Powerlevel10k to $ZSHRC"
}

install_config() {
  if [ -f "$HOME/.p10k.zsh" ]; then
    ok "Using existing ~/.p10k.zsh"
  elif [ -f "$SCRIPT_DIR/p10k.zsh" ]; then
    cp "$SCRIPT_DIR/p10k.zsh" "$HOME/.p10k.zsh"
    ok "Installed prompt config from $SCRIPT_DIR/p10k.zsh"
  else
    ok "No ~/.p10k.zsh yet; the configuration wizard will start the first time you open zsh"
  fi
}

set_default_shell() {
  [ "$CHSH" = 1 ] || return 0
  local zsh_path
  zsh_path="$(command -v zsh)"
  if [ "$(basename "${SHELL:-}")" = zsh ]; then
    ok "zsh is already your default shell"
    return
  fi
  if ! confirm "Make zsh ($zsh_path) your default shell?"; then
    info "Skipped. To do it later: chsh -s $zsh_path"
    return
  fi
  if ! grep -qxF "$zsh_path" /etc/shells 2>/dev/null; then
    echo "$zsh_path" | $SUDO tee -a /etc/shells >/dev/null
  fi
  chsh -s "$zsh_path" && ok "Default shell changed to zsh (takes effect on next login)"
}

uninstall() {
  info "Removing Powerlevel10k blocks from $ZSHRC"
  [ -f "$ZSHRC" ] || { ok "No $ZSHRC found"; return; }
  if ! grep -qxF "$TOP_BEGIN" "$ZSHRC" && ! grep -qxF "$BOT_BEGIN" "$ZSHRC"; then
    ok "No blocks from this script found"
    return
  fi
  backup_zshrc
  local tmp
  tmp="$(mktemp)"
  strip_blocks > "$tmp"
  cat "$tmp" > "$ZSHRC"
  rm -f "$tmp"
  ok "Removed. Powerlevel10k itself, fonts and ~/.p10k.zsh were left in place."
  if [ "$OS" = macos ] && has brew; then
    info "To fully remove: brew uninstall powerlevel10k"
  else
    info "To fully remove: rm -rf $P10K_GIT_DIR"
  fi
}

main() {
  if [ "$UNINSTALL" = 1 ]; then
    uninstall
    return
  fi

  info "Setting up Powerlevel10k on $OS"
  ensure_deps
  install_p10k
  install_fonts
  configure_zshrc
  install_config
  set_default_shell

  echo
  info "Done! Next steps:"
  echo "  1. Set your terminal font to 'MesloLGS NF' (or any Nerd Font)."
  echo "     macOS Terminal/iTerm2: Settings -> Profiles -> Text -> Font"
  echo "  2. Start a new shell:  exec zsh"
  echo "  3. Optional: re-run the prompt wizard with  p10k configure"
}

main
