# qylock

A Quickshell lock screen with animated themes, for Hyprland on NixOS. A
private fork of [Darkkal44/qylock](https://github.com/Darkkal44/qylock), cut
down to the lock screen and the themes I use. It is built and installed by
alv-nix, which also supplies the fonts that can't be committed here and the
PAM services.

## Layout

- `quickshell-lockscreen/`: the lock screen. `lock.sh` starts Quickshell on
  `lock_shell.qml`, which holds the Wayland session lock (`ext-session-lock-v1`)
  and loads a theme on every screen.
- `themes/<name>/`: one theme each (`Main.qml`, `theme.conf`, its background
  and `font/`). `clockwork/` holds three variants.

## Credits

Themes by [Darkkal44](https://github.com/Darkkal44) and the upstream
contributors. Wallpapers and fonts, as credited upstream:

| Theme | Wallpaper | Font |
|:---|:---|:---|
| Clockwork | [WallsFlow](https://wallsflow.com/live-wallpapers/abstract/321-clock-mechanism-live-wallpaper.html) | Outfit |
| Dog Samurai | [MoeWalls](https://moewalls.com/others/doge-samurai-crying-live-wallpaper/) | Orbitron |
| Enfield | [WallsFlow](https://wallsflow.com/live-wallpapers/games/777-arknights-endfield-sakura-sanctuary-live-wallpaper.html) | Orbitron |
| Field | [MoeWalls](https://moewalls.com/anime/fading-away-live-wallpaper/) | Orbitron |
| Forest | [MoeWalls](https://moewalls.com/landscape/in-the-early-morning-forest-live-wallpaper/) | Figtree |
| The Last of Us | [MoeWalls](https://moewalls.com/games/the-last-of-us-sunset-live-wallpaper/) | Outfit |
| Man · Bicycle | [MoeWalls](https://moewalls.com/landscape/traveling-with-the-bicycle-live-wallpaper/) | Itim |
| Nine Sols | - | DejaVu Sans |
| Nothing | - | NDot55, NType82 |
| Pixel · Dusk City | [WallsFlow](https://wallsflow.com/live-wallpapers/pixel-art/505-pixel-dusk-city-retro-anime-streets-live-wallpaper.html) | Pixelify Sans |
| Pixel · Emerald | - | Pixelify Sans |
| Pixel · Hollow Knight | [MoeWalls](https://moewalls.com/pixel-art/hollow-knight-3-live-wallpaper/) | Pixelify Sans |
| Pixel · Munchlax | [MoeWalls](https://moewalls.com/pixel-art/munchlax-sleeping-on-the-field-pixel-live-wallpaper/) | Pixelify Sans |
| Pixel · Night City | [WallsFlow](https://wallsflow.com/live-wallpapers/pixel-art/400-night-city-pixel-art-cyberpunk-live-wallpaper.html) | Pixelify Sans |
| Pixel · Rainy Room | [MoeWalls](https://moewalls.com/pixel-art/pixel-room-rainy-night-live-wallpaper/) | Pixelify Sans |
| Pixel · Sakura | - | Pixelify Sans |
| Pixel · Skyscrapers | [WallsFlow](https://wallsflow.com/live-wallpapers/pixel-art/61-pixel-city.html) | Pixelify Sans |
| Pixel · Waterfall | - | Pixelify Sans |
| Honkai: Star Rail | [YouTube](https://www.youtube.com/watch?v=Pz7Tu25EyXI) | DIN Next (from alv-nix) |
| Sword | [WallsFlow](https://wallsflow.com/live-wallpapers/anime/761-silent-katana-forest-samurai-live-wallpaper.html) | The Last Shuriken |
| Winter | [MoeWalls](https://moewalls.com/landscape/winter-forest-snow-live-wallpaper/) | Orbitron |
| Women · Umbrella | [MoeWalls](https://moewalls.com/anime/women-with-umbrella-live-wallpaper/) | Itim |
| Wuthering Waves | [YouTube](https://www.youtube.com/watch?v=xKKqi1zLrZ4) | Orbitron |

## License

GPL-3.0, as upstream: see `LICENSE`.
