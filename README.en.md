# VsKy Music Widget — OBS Studio / Streamlabs Desktop

[Русский](README.md) | [English](README.en.md)

**Author:** Vs_Ky · [Twitch](https://www.twitch.tv/vs_ky) · [Telegram](https://t.me/imvs_ky) · [YouTube](https://www.youtube.com/@Vs_Ky) · [TikTok](https://www.tiktok.com/@vs_ky7) · [Instagram](https://www.instagram.com/vs_ky/)

A local Windows now-playing overlay for OBS Studio and Streamlabs Desktop with artwork, artist, title, time and progress. Long track and artist names scroll smoothly; short labels stay still. Hides on pause/stop. Six styles: Battle-inspired, Glass, Compact, Spotify Line, Pulse and Vinyl Ring.

**Support the author:** [DonationAlerts](https://www.donationalerts.com/r/vs_ky)

## Download

[Download ZIP](https://github.com/VsKy76/VK-Fast-Yandex-Music-Widget-OBS-Streamlabs/archive/refs/heads/main.zip). Windows 10/11. No separate account or API key needed.

## Setup

1. Download and extract the repository ZIP to a permanent folder.
2. Start VK Fast or Yandex Music (with PulseSync if needed).
3. Run **Enable-AutoStart.cmd** once. The widget will start silently when VK Fast or Yandex Music opens, including after a Windows restart. Alternatively run Start.cmd and keep it open.
4. Open http://127.0.0.1:38765/ to choose a design and source.
5. Click Copy URL; in OBS Studio add a Browser source, disable Local file, paste the URL and set the size listed on the preview (default 440 × 150).
6. Verify playback, pause, and track changes. The demo option is for preview only.

### Streamlabs Desktop

In Sources, click + → Browser Source → Add Source. Paste the same overlay URL and use the selected design's width and height. The overlay has a transparent background; no extra CSS or Streamlabs account is needed for the widget itself. Configure audio separately if desired.

[Streamlabs Browser Source documentation](https://streamlabs.com/content-hub/post/introducing-browser-source-interaction-for-streamlabs-desktop).

The helper binds only to localhost. It uses Windows media-session metadata for VK Fast and Yandex Music, with the local PulseSync API as an optional fallback; it handles no credentials and downloads or plays no music. Audio routing in OBS Studio or Streamlabs Desktop is independent.

Classic design inspired by [Battlebeats](https://github.com/Maks1mio/Yandex-Music-Widget-for-OBS), independently implemented.

To disable automatic startup, run **Disable-AutoStart.cmd**. Keep the installation folder in place; if you move it, run Enable-AutoStart.cmd again.


### Compatibility

Tested with OBS Studio on Windows. Streamlabs Desktop uses the same browser-source interface; a direct test in Streamlabs has not yet been performed.
