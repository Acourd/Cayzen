#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="${SCRIPT_DIR}/src"
OUT_DIR="${SCRIPT_DIR}/cayzen"
SASSC_OPT=(-M -t expanded)

if ! command -v sassc >/dev/null 2>&1; then
  echo "Error: sassc is required to build Cayzen from SCSS." >&2
  echo "Install it with: sudo apt install -y sassc" >&2
  exit 1
fi

cleanup() {
  rm -f "${SRC_DIR}/sass/_tweaks-temp.scss" \
        "${SRC_DIR}/sass/gnome-shell/_common-temp.scss" \
        "${SRC_DIR}/main/gnome-shell/gnome-shell-Cayzen-temp.scss"
}
trap cleanup EXIT

cp "${SRC_DIR}/sass/_tweaks.scss" "${SRC_DIR}/sass/_tweaks-temp.scss"

echo "==> Building GTK 3.0..."
mkdir -p "${OUT_DIR}/gtk-3.0/assets"
sassc "${SASSC_OPT[@]}" "${SRC_DIR}/main/gtk-3.0/gtk-Dark.scss" "${OUT_DIR}/gtk-3.0/gtk.css"
cp "${OUT_DIR}/gtk-3.0/gtk.css" "${OUT_DIR}/gtk-3.0/gtk-dark.css"
rm -rf "${OUT_DIR}/gtk-3.0/assets"
mkdir -p "${OUT_DIR}/gtk-3.0/assets"
cp -a "${SRC_DIR}/assets/gtk/assets/." "${OUT_DIR}/gtk-3.0/assets/"
cp -a "${SRC_DIR}/assets/gtk/symbolics/." "${OUT_DIR}/gtk-3.0/assets/"

echo "==> Building GTK 4.0 / Libadwaita..."
mkdir -p "${OUT_DIR}/gtk-4.0/assets"
sassc "${SASSC_OPT[@]}" "${SRC_DIR}/main/libadwaita/libadwaita-Dark.scss" "${OUT_DIR}/gtk-4.0/gtk.css"
cp "${OUT_DIR}/gtk-4.0/gtk.css" "${OUT_DIR}/gtk-4.0/gtk-dark.css"
rm -rf "${OUT_DIR}/gtk-4.0/assets"
mkdir -p "${OUT_DIR}/gtk-4.0/assets"
cp -a "${SRC_DIR}/assets/gtk/assets/." "${OUT_DIR}/gtk-4.0/assets/"
cp -a "${SRC_DIR}/assets/gtk/symbolics/." "${OUT_DIR}/gtk-4.0/assets/"

echo "==> Building Cinnamon..."
mkdir -p "${OUT_DIR}/cinnamon"
sassc "${SASSC_OPT[@]}" "${SRC_DIR}/main/cinnamon/cinnamon-Dark.scss" "${OUT_DIR}/cinnamon/cinnamon.css"

echo "==> Building GNOME Shell (46, 47, 48-51)..."
mkdir -p "${OUT_DIR}/gnome-shell/assets"

# Sync clean GNOME Shell SVG assets
cp -a "${SRC_DIR}/assets/gnome-shell/common-assets/." "${OUT_DIR}/gnome-shell/assets/"
cp -a "${SRC_DIR}/assets/gnome-shell/assets-Dark/." "${OUT_DIR}/gnome-shell/assets/"

cat > "${SRC_DIR}/main/gnome-shell/gnome-shell-Cayzen-temp.scss" <<'EOF'
$variant: 'dark';
$topbar: 'dark';

@import '../../sass/colors';
@import '../../sass/gnome-shell/variables';
@import '../../sass/gnome-shell/drawing';
@import '../../sass/gnome-shell/common-temp';
@import '../../sass/gnome-shell/cayzen-overrides';
EOF

for ver in 46 47 48; do
  echo "  -> GNOME Shell ${ver}..."
  sed -e "s/@import 'widgets-40-0';/@import 'widgets-${ver}-0';/" \
      -e "s/@import 'extensions-40-0';/@import 'extensions-46-0';/" \
      "${SRC_DIR}/sass/gnome-shell/_common.scss" > "${SRC_DIR}/sass/gnome-shell/_common-temp.scss"
  sassc "${SASSC_OPT[@]}" "${SRC_DIR}/main/gnome-shell/gnome-shell-Cayzen-temp.scss" \
        "${OUT_DIR}/gnome-shell/gnome-shell-${ver}.css"
done

# Default gnome-shell.css targets GNOME 46 (install.sh automatically picks 46, 47, or 48-51)
cp "${OUT_DIR}/gnome-shell/gnome-shell-46.css" "${OUT_DIR}/gnome-shell/gnome-shell.css"

echo "==> Build complete!"
