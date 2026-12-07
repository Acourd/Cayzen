# Cayzen

Modern dark slate GTK & GNOME Shell theme with sage teal accents (`#181c24` / `#13171f` / `#1f242f` / `#83a598`), rebuilt on a clean SCSS architecture for **GNOME 46–51**, **GTK 4 / Libadwaita**, **GTK 3**, and **Cinnamon**.

<img src="https://i.postimg.cc/gJhtCQ14/Captura-desde-2024-02-09-19-57-39.png" alt="Cayzen preview"/>

## Compatibility

- **GNOME Shell:** Native versioned builds for **GNOME 46**, **GNOME 47**, and **GNOME 48–51** (automatic version detection during install)
- **GTK 4 / Libadwaita:** Native Libadwaita 1.5–1.9+ styling (automatic `:root` CSS variables enabled on GNOME 47+ / GTK 4.16+)
- **GTK 3 / GTK 2 / Cinnamon:** Unified Cayzen dark slate & sage teal palette

## Installation

Clone the repository and run the installer (precompiled CSS is included, no build tools required to install):

```bash
git clone https://github.com/Acourd/Cayzen.git
cd Cayzen
chmod +x install.sh
./install.sh --apply
# Include -l / --libadwaita to also theme GTK 4 / Libadwaita apps in ~/.config/gtk-4.0:
./install.sh -l --apply
```

### Installer Options

| Option | Description |
| --- | --- |
| `--apply` | Applies the GTK theme, dark color scheme, and GNOME Shell theme immediately (requires the **User Themes** extension). |
| `-l`, `--libadwaita` | Opt-in: links GTK 4 / Libadwaita into `~/.config/gtk-4.0` (safely backs up any existing files or symlinks first). |
| `--panel floating` | *(Default)* Keeps Cayzen's signature floating rounded top bar. |
| `--panel standard` | Uses a standard full-width GNOME top bar (useful if you don't use *Hide Top Bar*). |
| `--flatpak` | Grants Flatpak apps read-only access to `~/.config/gtk-4.0` and `~/.themes`. |
| `--system` | Installs system-wide to `/usr/share/themes/Cayzen` (run with `sudo`). |
| `-r`, `--uninstall` | Removes Cayzen and restores `~/.config/gtk-4.0` only if it was linked by Cayzen (never touches other themes). |

## Building from SCSS Sources

To customize colors (`src/sass/_color-palette-cayzen.scss`) or GNOME Shell overrides (`src/sass/gnome-shell/_cayzen-overrides.scss`) and recompile:

```bash
sudo apt install -y sassc
./build.sh
./install.sh --apply
```

## Recommendations & Credits

- If you use the default floating top bar (`--panel floating`), installing [Hide Top Bar](https://extensions.gnome.org/extension/545/hide-top-bar/) prevents maximized windows from colliding with the floating panel. Otherwise, use `./install.sh --panel standard --apply`.
- Licensed under **GPL-3.0**. Visual identity originally inspired by [Catppuccin GTK](https://github.com/catppuccin/gtk); modern GNOME 46–51 / Libadwaita SCSS engine adapted from [Colloid GTK Theme](https://github.com/vinceliuice/Colloid-gtk-theme).
