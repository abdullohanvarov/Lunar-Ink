# Lunar Ink by mooncat

![Lunar Ink title card](org.mooncat.lunarink/contents/previews/preview.png)

A Plasma 6 Global Theme with a slim top bar, a centered clock, media controls, a floating dock and three desktop widgets. The public edition uses the system wallpaper, Breeze icons and generic pinned apps. The optional companion adds a lavender color scheme and matching tray styling.

## Install

Install the Global Theme archive from KDE Store. For the complete setup run this command **before** selecting Desktop Layout in System Settings.

```sh
bash "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/look-and-feel/org.mooncat.lunarink/contents/setup/install.sh"
```

From a checkout of this repository, run the following command instead.

```sh
bash org.mooncat.lunarink/contents/setup/install.sh
```

Run as your desktop user. The installer backs up affected settings under ~/.local/state/lunar-ink, installs widgets and launchers, and updates the top panel tray or the only existing tray. It may restart Plasma Shell. On other sessions sign out and back in. Select **Lunar Ink** in Global Theme settings and enable **Desktop Layout** to replace your current panels and widgets. You can also append `layout` to the installer command and confirm the replacement in the terminal. With no companion, the theme uses Breeze Dark and standard Plasma spacers and omits unavailable widgets.

To recover previous settings, log out of Plasma and restore the affected configuration files from the timestamped backup's config directory to ~/.config. Restore replaced packages from data to ~/.local/share. Review installed.txt before removing files because some components may be shared.

## Compatibility and privacy

- Target environment is Plasma 6.3.6 on Debian 13, 1920×1080. A different tray or battery applet version may skip the overrides. The media spacer uses Plasma's private MPRIS API. Panel Colorizer is optional.
- Notes writes to ~/Documents/Notes. Chat uses KDE Wallet and your own provider keys. It sends prompts and recent context to the provider you choose. The widgets share any existing Dusk preferences on this computer.
- Screen Translate recognizes selected text locally with Tesseract and sends the text to Gemini. Search Screen sends the selected image to Google Lens using Firefox. Weather requests the default London forecast from Open-Meteo. Edit the weather widget's main.qml to change the city and coordinates.
- For all screen tools and Chat, install Python 3 with requests, dbus and PyQt6, KDE Wallet, Spectacle, Firefox, gtk-launch, systemd-run, flock and Tesseract with eng, rus and uzb data. The shell widgets also use Plasma 5 support QML, KDE syntax highlighting and system monitor sensors.

## Credits and licenses

Design and integration by mooncat. The layout and installer are GPL-3.0-or-later. See [license files and component sources](org.mooncat.lunarink/contents/setup/). Dusk and Lunar widgets carry MIT metadata. The theme grew out of a desktop originally configured with jomada's Nothing. Its assets are not bundled.

- [Catppuccin KDE](https://github.com/catppuccin/kde) provides the Mocha Lavender palette under MIT. The scheme has been renamed for this package.
- [KDE Plasma Workspace](https://invent.kde.org/plasma/plasma-workspace/-/tree/v6.3.6/applets) provides the tray and battery sources. Changes add compact rounded icons, separators, a battery indicator and an arrow controlled by a per-tray preference. Original copyright and LGPL notices remain in the source.
- [KDE Plasma Desktop](https://invent.kde.org/plasma/plasma-desktop/-/tree/v6.3.6/applets/panelspacer) provides Marco Martin's spacer, adapted to host the media controls. See its SPDX notice and GPL text.
- [Panel Colorizer by Luis Bocanegra](https://github.com/luisbocanegra/plasma-panel-colorizer) is detected when installed separately.
