# figma-desktop-linux

Unofficial native desktop app for [Figma](https://www.figma.com), written in Rust
with `tao` + `wry` (WebKitGTK on Linux). Persistent login, external links open in
your browser, downloads go to `~/Downloads`.

## Dev
    nix develop        # or: direnv allow
    cargo run

## Build / run via Nix
    nix build
    nix run

## Troubleshooting
GPU rendering is on by default. If you get blank frames or broken scrolling, try
`WEBKIT_DISABLE_DMABUF_RENDERER=1 figma-desktop` (slower software-ish path).

## Shortcuts
Ctrl+R / F5 reload · Alt+←/→ back/forward · Alt+Home home · Ctrl +/-/0 zoom · F11 fullscreen · Ctrl+Q quit

## Themes
Custom CSS lives in `~/.config/figma-desktop/custom.css` (created on first run).
Changes apply live. Use right-click > Inspect to find selectors/variables.

## Packaging
`packaging/figma.desktop` + `packaging/figma-desktop.png` are installed by the Nix build
(desktop entry, hicolor icons, pixmap). Without Nix:

    install -Dm644 packaging/figma.desktop ~/.local/share/applications/figma-desktop.desktop
    install -Dm644 packaging/figma-desktop.png ~/.local/share/icons/hicolor/512x512/apps/figma-desktop.png
