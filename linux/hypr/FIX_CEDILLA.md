# Cedilla on the US international layout

With `us` + `intl`, typing `'` then `c` produces `ć` by default. Three pieces
together make it produce `ç` everywhere:

1. **`~/.XCompose`** (linked from `linux/XCompose`) overrides the compose
   sequence. Everything built on libxkbcommon reads it: WezTerm, Qt apps
   (quickshell included) and GTK4 apps. The quotes in that file must be
   straight (`"ç"`). Curly quotes make every reader silently drop the rule.

2. **ibus as the Wayland input method**, started from `autostart.lua` with
   `ibus start --type wayland`. Chrome on Wayland ignores `~/.XCompose` and
   composes dead keys with its own built-in table, so it only gets `ç` when an
   input method hands it the composed text. No Chrome flag is needed.

3. **`GTK_IM_MODULE=cedilla`** and friends in `envs.lua` cover GTK3 and X11
   apps.

## Checking it

```bash
# Should print: <dead_acute> <c> : "ç" ccedilla
xkbcli compile-compose --file ~/.XCompose | grep '<dead_acute> <c>'

# Should list ibus-ui-gtk3 with --enable-wayland-im
pgrep -a ibus
```

Apps read all of this at startup, so restart an app after changing anything
here.
