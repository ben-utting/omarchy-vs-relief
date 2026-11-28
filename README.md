# VS Relief for Omarchy

A visual snow relief filter for [Omarchy](https://omarchy.org): a faint layer of animated static over your
screen, which some people with visual snow syndrome find makes their own visual noise less noticeable.

![VS Relief settings panel in the Omarchy bar](preview.png)

Hyprland draws the static itself, as a screen shader. It is not a window, so it can never block your mouse
or keyboard, and it covers every monitor and workspace.

> This is not a medical device or treatment. If the filter makes your symptoms worse, turn it off.

## Install

```bash
omarchy plugin add https://github.com/ben-utting/omarchy-vs-relief --enable
```

This adds an eye icon to the right of your bar.

- **Left click:** opens the settings panel: on/off, opacity, speed, and pattern.
- **Right click:** turns the filter on or off.

If you left the filter on, it comes back when you log in and after Hyprland reloads its config.

## Keyboard shortcuts (optional)

Plugins can't add Hyprland keybindings themselves. To add them yourself, put these lines in
`~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + V", "Toggle visual snow filter", "omarchy-shell -q vs-relief toggle")
o.bind("SUPER + SHIFT + ALT + V", "Visual snow filter settings", "omarchy-shell -q vs-relief-panel toggle")
```

## Settings

| Setting | Range | Default |
|---|---|---|
| Opacity | 1–16 | 16 |
| Speed | 0 (still) – 20 | 10 |
| Pattern | B&W, Pixelated, Dots, Colour | B&W |

Settings are saved to `~/.config/vs-relief/settings`.

You can also change them from a terminal with the bundled script:

```bash
~/.config/omarchy/plugins/ben-utting.vs-relief/bin/vs-relief set opacity 10
```

## Screen recording

- **OBS Window Capture** records the window without the static. Use this to see the filter while you record.
- **Full-screen capture** (OBS Screen Capture, screenshots) **includes the static**. Hyprland applies screen
  shaders before handing frames to capture tools.

## Performance

To animate the static, Hyprland has to redraw every monitor on every frame while the filter is on. It does
this by turning off `debug:damage_tracking` and `debug:vfr`, which uses some extra GPU, more on
high-refresh monitors. Set **Speed** to **Still** to avoid this.

Turning the filter off, or disabling the plugin, puts both settings back to Hyprland's defaults.

## Remove

```bash
omarchy plugin remove ben-utting.vs-relief
```

This removes the filter immediately. To also delete your settings, remove `~/.config/vs-relief` and
`~/.local/state/vs-relief`.

## Credits and licence

Inspired by [Visual Snow Relief Overlay](https://github.com/belvederef/visual-snow-relief-overlay) by
Francesco Belvedere. VS Relief is a rewrite for Hyprland that keeps the original's patterns and opacity
and speed scales.

Licensed under the GNU GPL v3.0, the same licence as the original. See [LICENSE](LICENSE).
