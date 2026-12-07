#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_THEME_DIR="${SCRIPT_DIR}/cayzen"
THEME_NAME="Cayzen"

DEST_DIR="${HOME}/.themes"
GTK4_CONFIG_DIR="${HOME}/.config/gtk-4.0"
PANEL_STYLE="floating"
INSTALL_LIBADWAITA=false
APPLY_THEME=false
SETUP_FLATPAK=false
UNINSTALL=false

usage() {
  cat <<'EOF'
Cayzen Theme Installer (GNOME 46-51 / GTK 3 & GTK 4 / Libadwaita)

Usage:
  ./install.sh [OPTIONS]

Options:
  --dest DIR          Install theme into DIR/Cayzen (default: ~/.themes)
  --system            Install system-wide into /usr/share/themes/Cayzen (requires sudo)
  --panel STYLE       Top bar style: "floating" (default, signature Cayzen bar)
                      or "standard" (full-width GNOME top bar)
  -l, --libadwaita    Link GTK 4 / Libadwaita theme into ~/.config/gtk-4.0
                      (opt-in; safely backs up existing files or symlinks first)
  --no-libadwaita     Skip ~/.config/gtk-4.0 (default behavior, kept for compatibility)
  --flatpak           Allow Flatpak apps to use Cayzen (read-only theme access)
  --apply             Apply GTK + GNOME Shell theme immediately via gsettings
  -r, --uninstall     Remove Cayzen and restore ~/.config/gtk-4.0 only if linked by Cayzen
  -h, --help          Show this help message

Examples:
  ./install.sh --apply
  ./install.sh -l --apply
  ./install.sh -l --panel standard --flatpak --apply
  ./install.sh --uninstall
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dest)
      [[ $# -ge 2 ]] || { echo "Error: --dest requires a directory path" >&2; exit 1; }
      DEST_DIR="$2"
      shift 2
      ;;
    --system)
      DEST_DIR="/usr/share/themes"
      shift
      ;;
    --panel)
      [[ $# -ge 2 ]] || { echo "Error: --panel requires 'floating' or 'standard'" >&2; exit 1; }
      if [[ "$2" != "floating" && "$2" != "standard" ]]; then
        echo "Error: --panel must be 'floating' or 'standard' (got '$2')" >&2
        exit 1
      fi
      PANEL_STYLE="$2"
      shift 2
      ;;
    -l|--libadwaita)
      INSTALL_LIBADWAITA=true
      shift
      ;;
    --no-libadwaita)
      INSTALL_LIBADWAITA=false
      shift
      ;;
    --flatpak)
      SETUP_FLATPAK=true
      shift
      ;;
    --apply)
      APPLY_THEME=true
      shift
      ;;
    -r|--remove|-u|--uninstall)
      UNINSTALL=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

TARGET_THEME_DIR="${DEST_DIR}/${THEME_NAME}"

detect_gnome_major() {
  if command -v gnome-shell >/dev/null 2>&1; then
    gnome-shell --version 2>/dev/null | sed -nE 's/.* ([0-9]+)\..*/\1/p' | head -n1
  else
    echo ""
  fi
}

detect_gtk4_minor() {
  if command -v gtk4-launch >/dev/null 2>&1; then
    gtk4-launch --version 2>/dev/null | sed -nE 's/^4\.([0-9]+)\..*/\1/p' | head -n1
  else
    echo ""
  fi
}

is_cayzen_gtk4_link() {
  local path="$1"
  [[ -L "${path}" ]] || return 1
  local target=""
  target="$(readlink "${path}" 2>/dev/null || true)"
  [[ "${target}" == "${TARGET_THEME_DIR}/gtk-4.0/"* ]]
}

do_uninstall() {
  echo "Uninstalling ${THEME_NAME}..."
  if [[ -d "${TARGET_THEME_DIR}" ]]; then
    rm -rf "${TARGET_THEME_DIR}"
    echo "  Removed ${TARGET_THEME_DIR}"
  else
    echo "  ${TARGET_THEME_DIR} not found (already removed)"
  fi

  if [[ -d "${GTK4_CONFIG_DIR}" ]]; then
    local removed_any=false
    for item in gtk.css gtk-dark.css assets; do
      if is_cayzen_gtk4_link "${GTK4_CONFIG_DIR}/${item}"; then
        rm -f "${GTK4_CONFIG_DIR}/${item}"
        removed_any=true
      fi
    done

    if [[ "${removed_any}" == true ]]; then
      local latest_backup=""
      latest_backup="$(ls -1dt "${GTK4_CONFIG_DIR}"/.cayzen-backup-* 2>/dev/null | head -n1 || true)"
      if [[ -n "${latest_backup}" && -d "${latest_backup}" ]]; then
        cp -a "${latest_backup}/." "${GTK4_CONFIG_DIR}/"
        rm -rf "${latest_backup}"
        echo "  Restored previous ~/.config/gtk-4.0 from backup"
      else
        echo "  Removed Cayzen links from ${GTK4_CONFIG_DIR}"
      fi
    else
      echo "  Left ${GTK4_CONFIG_DIR} untouched (not linked to ${THEME_NAME})"
    fi
  fi

  echo "Done."
  exit 0
}

if [[ "${UNINSTALL}" == true ]]; then
  do_uninstall
fi

if [[ ! -d "${SRC_THEME_DIR}" ]]; then
  echo "Error: Theme source directory not found at ${SRC_THEME_DIR}" >&2
  exit 1
fi

GNOME_MAJOR="$(detect_gnome_major)"
GTK4_MINOR="$(detect_gtk4_minor)"
USE_LIBADWAITA_VARS=false

if [[ -n "${GNOME_MAJOR}" && "${GNOME_MAJOR}" -ge 47 ]]; then
  USE_LIBADWAITA_VARS=true
elif [[ -n "${GTK4_MINOR}" && "${GTK4_MINOR}" -ge 16 ]]; then
  USE_LIBADWAITA_VARS=true
fi

echo "Installing ${THEME_NAME}..."
echo "  Destination:   ${TARGET_THEME_DIR}"
echo "  Top bar style: ${PANEL_STYLE}"
if [[ -n "${GNOME_MAJOR}" ]]; then
  echo "  Detected:      GNOME Shell ${GNOME_MAJOR} (GTK 4.${GTK4_MINOR:-unknown})"
fi

mkdir -p "${DEST_DIR}"
rm -rf "${TARGET_THEME_DIR}"
cp -a "${SRC_THEME_DIR}" "${TARGET_THEME_DIR}"

# Select the exact native GNOME Shell stylesheet for the detected version (46, 47, or 48-51)
SHELL_TARGET_VER="46"
if [[ -n "${GNOME_MAJOR}" ]]; then
  if [[ "${GNOME_MAJOR}" -ge 48 ]]; then
    SHELL_TARGET_VER="48"
  elif [[ "${GNOME_MAJOR}" -eq 47 ]]; then
    SHELL_TARGET_VER="47"
  else
    SHELL_TARGET_VER="46"
  fi
fi
if [[ -f "${TARGET_THEME_DIR}/gnome-shell/gnome-shell-${SHELL_TARGET_VER}.css" ]]; then
  cp "${TARGET_THEME_DIR}/gnome-shell/gnome-shell-${SHELL_TARGET_VER}.css" \
     "${TARGET_THEME_DIR}/gnome-shell/gnome-shell.css"
  echo "  Shell target:  GNOME ${SHELL_TARGET_VER} (native SCSS build)"
fi

# Apply standard (full-width) top bar if requested
if [[ "${PANEL_STYLE}" == "standard" ]]; then
  python3 - "${TARGET_THEME_DIR}/gnome-shell/gnome-shell.css" <<'PYEOF'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
standard_panel = """/* CAYZEN_PANEL_START */
/* Top Bar (Standard full-width GNOME panel) */
#panel {
  background-color: #13171f;
  color: rgba(255, 255, 255, 0.8);
  font-weight: bold;
  font-size: 14px;
  font-feature-settings: "tnum";
  height: 36px;
  border-radius: 0;
  margin: 0;
  box-shadow: none;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  transition-duration: 250ms;
}
/* CAYZEN_PANEL_END */"""
txt_new, count = re.subn(
    r"/\* CAYZEN_PANEL_START \*/.*?/\* CAYZEN_PANEL_END \*/",
    standard_panel,
    txt,
    flags=re.DOTALL,
)
if count == 0:
    sys.exit("Error: CAYZEN_PANEL markers not found in gnome-shell.css")
p.write_text(txt_new, encoding="utf-8")
PYEOF
fi

# Append Libadwaita 1.6+ CSS custom properties on GNOME 47+ / GTK 4.16+
if [[ "${USE_LIBADWAITA_VARS}" == true && -f "${TARGET_THEME_DIR}/gtk-4.0/libadwaita-1.6-vars.css" ]]; then
  echo "  Enabling Libadwaita 1.6+ (:root) CSS variables for GNOME 47-51..."
  printf '\n' >> "${TARGET_THEME_DIR}/gtk-4.0/gtk.css"
  cat "${TARGET_THEME_DIR}/gtk-4.0/libadwaita-1.6-vars.css" >> "${TARGET_THEME_DIR}/gtk-4.0/gtk.css"
  printf '\n' >> "${TARGET_THEME_DIR}/gtk-4.0/gtk-dark.css"
  cat "${TARGET_THEME_DIR}/gtk-4.0/libadwaita-1.6-vars.css" >> "${TARGET_THEME_DIR}/gtk-4.0/gtk-dark.css"
fi

# Opt-in GTK 4 / Libadwaita override in ~/.config/gtk-4.0 (-l / --libadwaita)
if [[ "${INSTALL_LIBADWAITA}" == true ]]; then
  mkdir -p "${GTK4_CONFIG_DIR}"
  BACKUP_DIR="${GTK4_CONFIG_DIR}/.cayzen-backup-$(date +%Y%m%d%H%M%S)"
  NEED_BACKUP=false

  for item in gtk.css gtk-dark.css assets; do
    if [[ -e "${GTK4_CONFIG_DIR}/${item}" || -L "${GTK4_CONFIG_DIR}/${item}" ]]; then
      if ! is_cayzen_gtk4_link "${GTK4_CONFIG_DIR}/${item}"; then
        NEED_BACKUP=true
      fi
    fi
  done

  if [[ "${NEED_BACKUP}" == true ]]; then
    mkdir -p "${BACKUP_DIR}"
    for item in gtk.css gtk-dark.css assets; do
      if [[ -e "${GTK4_CONFIG_DIR}/${item}" || -L "${GTK4_CONFIG_DIR}/${item}" ]]; then
        if ! is_cayzen_gtk4_link "${GTK4_CONFIG_DIR}/${item}"; then
          mv "${GTK4_CONFIG_DIR}/${item}" "${BACKUP_DIR}/"
        else
          rm -f "${GTK4_CONFIG_DIR}/${item}"
        fi
      fi
    done
    echo "  Backed up existing ~/.config/gtk-4.0 items to ${BACKUP_DIR}"
  else
    rm -f "${GTK4_CONFIG_DIR}/gtk.css" "${GTK4_CONFIG_DIR}/gtk-dark.css" "${GTK4_CONFIG_DIR}/assets"
  fi

  ln -s "${TARGET_THEME_DIR}/gtk-4.0/gtk.css" "${GTK4_CONFIG_DIR}/gtk.css"
  ln -s "${TARGET_THEME_DIR}/gtk-4.0/gtk-dark.css" "${GTK4_CONFIG_DIR}/gtk-dark.css"
  ln -s "${TARGET_THEME_DIR}/gtk-4.0/assets" "${GTK4_CONFIG_DIR}/assets"
  echo "  Linked GTK 4 / Libadwaita theme in ${GTK4_CONFIG_DIR}"
else
  echo "  GTK 4 / Libadwaita: skipped (existing ~/.config/gtk-4.0 untouched; pass -l / --libadwaita to link)"
fi

# Optional Flatpak read-only override
if [[ "${SETUP_FLATPAK}" == true ]]; then
  if command -v flatpak >/dev/null 2>&1; then
    flatpak override --user --filesystem=xdg-config/gtk-4.0:ro --filesystem="${DEST_DIR}:ro"
    echo "  Configured Flatpak read-only theme access"
  else
    echo "  Warning: flatpak not found, skipping --flatpak" >&2
  fi
fi

# Optional immediate application via gsettings
if [[ "${APPLY_THEME}" == true ]]; then
  if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface gtk-theme "${THEME_NAME}" || true
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true

    if gsettings list-schemas 2>/dev/null | grep -qx 'org.gnome.shell.extensions.user-theme'; then
      gsettings set org.gnome.shell.extensions.user-theme name '' || true
      gsettings set org.gnome.shell.extensions.user-theme name "${THEME_NAME}" || true
      echo "  Applied GTK + GNOME Shell theme (${THEME_NAME})"
    else
      echo "  Applied GTK theme (${THEME_NAME}). Enable the 'User Themes' GNOME extension to apply the Shell theme."
    fi
  else
    echo "  Warning: gsettings not found, skipping --apply" >&2
  fi
fi

echo ""
echo "Cayzen installed successfully!"
if [[ "${APPLY_THEME}" == false ]]; then
  echo "Tip: Run './install.sh --apply' (add '-l' for Libadwaita/GTK 4 apps) or select '${THEME_NAME}' in GNOME Tweaks."
fi
