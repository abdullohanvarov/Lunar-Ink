# Lunar Ink 1.1.0

A twilight desktop for KDE Plasma 6 by [Abdulloh Anvarov](https://github.com/abdullohanvarov).

![Lunar Ink on a fresh Plasma profile](org.abdullohanvarov.lunarink/contents/previews/preview.png)

## Apply the desktop

1. Open **System Settings → Colors & Themes → Global Theme → Get New Global Themes**. Search for [Lunar Ink](https://store.kde.org/p/2385049/) and install it with its dependencies.
2. Select Lunar Ink and check **Appearance** and **Desktop Layout**. Applying the layout replaces your panels and desktop widgets. Save any custom layout you want to keep first.
3. Apply. The layout handles local widget and artwork registration automatically. No terminal or administrator access is needed for the desktop.

Upgrading from 1.0.x? The package ID changed to org.abdullohanvarov.lunarink. Switch to Breeze and remove the previous theme in Settings if both copies appear.

## What you get

- A mountain lake at dusk, lavender colors, a centered calendar, weather and CPU/RAM meters.
- A slim top panel with Files, Notes, Chat, screen translation, image search, centered clock and a compact tray. Media controls appear with compatible players.
- A floating dock that chooses launchers from installed applications. Bundled Papirus icons cover common launchers. Other icons use Papirus Dark when available or Breeze.
- KDE downloads Panel Colorizer, WhiteSur cursors and Catppuccin Mocha Modern window borders during installation. Internet access and compatible KDE Store providers are required. Extra blur depends on the optional native Panel Colorizer plugin.

Tested with a fresh user profile on Plasma 6.3.6 at 1920 × 1080, including a shell restart. Applications, hardware indicators, fonts and screen geometry vary by system.

## Local setup and privacy

The layout uses KDE's kpackagetool6 to install nine bundled applets for your user and Python 3 to link the icons and color scheme into your local data directory. Existing files are preserved. Switching themes leaves these widgets installed. The desktop expects a standard Plasma 6 installation with Plasma5Support and Python 3.

No personal notes, passwords or API keys are included. Weather queries Open-Meteo for the configured location (London by default). Chat uses your provider account and KWallet and sends the conversation context to the selected provider. Screen translation uses Spectacle and local Tesseract OCR, then sends recognized text to Gemini using your Chat credentials. These optional tools need Python Requests and D-Bus bindings. Translation also needs PyQt6 and Tesseract language data for English, Russian and Uzbek. Image search sends the selected region to Google Lens on request.

## Credits and licensing

The layout grew out of a customization of jomada's Nothing theme. Lunar Ink uses new AI-generated wallpaper and logo artwork. The theme is GPL-3.0-or-later. See the license files under contents for component terms.

- [Plasma panel spacer](https://invent.kde.org/plasma/plasma-desktop/-/tree/v6.3.6/applets/panelspacer) by Marco Martin and KDE contributors, adapted for the tray.
- [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) by Papirus Development Team, selected launcher icons under GPLv3.
- [Catppuccin KDE](https://github.com/catppuccin/kde), Mocha Lavender colors under MIT.
- Dependencies from KDE Store include [Panel Colorizer](https://store.kde.org/p/2130967/) by luisbocanegra, [WhiteSur](https://store.kde.org/p/1411743/) by vinceliuice and [Catppuccin Aurorae](https://store.kde.org/p/2135229/).
