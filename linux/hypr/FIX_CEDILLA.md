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

3. **`GTK_IM_MODULE=cedilla`** in `envs.lua` covers GTK3 apps.

4. **`XMODIFIERS=@im=none`** in `envs.lua` covers plain X11 apps. It tells
   Xlib to compose by itself, which makes it read `~/.XCompose`. Naming an
   input method server that is not running (the old `@im=xim`) is worse than
   leaving it unset: opening the input method fails and dead keys stop
   composing altogether.

## Steam games

Steam launches every game with `LC_ALL=C`. In that locale Xlib has no dead
key sequences, so `'` types a bare `´`. Override it per game, in the game's
launch options:

```
LC_ALL=en_US.UTF-8 XMODIFIERS=@im=none %command%
```

## Checking it

```bash
# Should print: <dead_acute> <c> : "ç" ccedilla
xkbcli compile-compose ~/.XCompose | grep '<dead_acute> <c>'

# Should list ibus-ui-gtk3 with --enable-wayland-im
pgrep -a ibus
```

Apps read all of this at startup, so restart an app after changing anything
here.
