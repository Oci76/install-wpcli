#!/usr/bin/env bash
set -euo pipefail

WPCLI_URL="https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar"

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "ERROR: Hiányzó parancs: $1"
    exit 1
  }
}

is_noexec_mount() {
  # Visszaadja: 0 ha noexec, 1 ha nem
  local target="$1"
  local mount_opts
  mount_opts="$(findmnt -no OPTIONS "$target" 2>/dev/null || true)"
  if [[ -z "$mount_opts" ]]; then
    # Ha a target nem külön mount, akkor a / opcióit nézzük
    mount_opts="$(findmnt -no OPTIONS / 2>/dev/null || true)"
  fi
  [[ "$mount_opts" == *noexec* ]]
}

main() {
  need_cmd curl
  need_cmd php
  need_cmd sudo

  TMPDIR="$(mktemp -d)"
  trap 'rm -rf "$TMPDIR"' EXIT

  echo "==> Letöltés: $WPCLI_URL"
  curl -fsSL -o "$TMPDIR/wp-cli.phar" "$WPCLI_URL"

  echo "==> Ellenőrzés (php wp-cli.phar --info)"
  php "$TMPDIR/wp-cli.phar" --info >/dev/null

  echo "==> Célhely kiválasztása"
  DEST_DIR="/usr/local/bin"
  if is_noexec_mount "$DEST_DIR"; then
    echo "   FIGYELEM: $DEST_DIR noexec mounton van. /usr/bin lesz használva."
    DEST_DIR="/usr/bin"
  fi

  DEST="$DEST_DIR/wp"

  echo "==> Telepítés ide: $DEST"
  sudo mkdir -p "$DEST_DIR"
  sudo mv "$TMPDIR/wp-cli.phar" "$DEST"

  echo "==> Jogok beállítása"
  sudo chown root:root "$DEST"
  sudo chmod 755 "$DEST"

  # Biztos ami biztos: könyvtárak is legyenek futtathatók/átjárhatók
  if [[ "$DEST_DIR" == "/usr/local/bin" ]]; then
    sudo chmod 755 /usr/local /usr/local/bin || true
  fi

  echo "==> Kész. WP-CLI info:"
  "$DEST" --info
}

main "$@"
