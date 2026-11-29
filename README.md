<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./README/atlantic-logo-white.png">
    <source media="(prefers-color-scheme: light)" srcset="./README/atlantic-logo-dark.png">
    <img alt="Atlantic V5" src="./README/atlantic-logo-dark.png" width="560">
  </picture>
</p>
<h2 align="center">
  Atlantic V5 — the same toolkit you know, rebuilt around a smoother interface.
  <br/>
  Rises up to the top while remaining completely untouchable.
</h2>

## What's new in V5

- **New identity.** The interface now carries the Atlantic V5 wordmark, a dedicated accent detail and matching icons.
- **Refined skin.** A slightly cooler, deeper light palette, crisper text contrast, softer corners and a subtle glass sheen — same layout, same muscle memory.
- **Motion pass.** Eased window expand/collapse, spring-loaded toggles, animated module accent stripes, hover feedback, a staggered entrance when the menu opens, smoother notifications and a search field that lights up when focused.
- **Performance first.** All transitions run through one small helper, tweens are cancelled per object, and the whole motion layer can be disabled from `GUI → Settings → GUI → Interface animations` on lower end devices.
- **One repository.** Sources, the build workflow and the compiled output (`dist/`) all live here, so the loader always serves the build that matches this code.

## Install

1. Download the scripting utility of your choice.
2. Execute the provided loadstring:

```luau
loadstring(game:HttpGet("https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/main/NewMainScript.lua", true))()
```

## Repository layout

| Path | Purpose |
| --- | --- |
| `src/guis/new` | Interface sources (`base.lua`, `init.lua`, `components/`, `libraries/`, `overlays/`, `assets/`) |
| `src/games` | Per-game modules |
| `src/libraries` | Core libraries (entity, prediction, vm, hash, drawing) |
| `dist/` | Compiled output served to the loader, rebuilt on every push to `main` |

The loader reads the latest commit of this repository, downloads `dist/` into the local `atlanticv5` folder and refreshes it whenever a new build is pushed.

## Possible issues

Most of the time the scripting utility is at fault. Make sure it supports file functions and the debug library, does not ship half baked reimplementations of them and behaves the same across every usage.

If that is not the case:

1. Delete the `atlanticv5` folder with the game closed.
2. Make sure you have a connection to the [main loadstring](https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/main/NewMainScript.lua).
3. Make sure no external script is conflicting with Atlantic.

## Developers & Credits

Atlantic V5 is a redesign of the [VapeV4ForRoblox](https://github.com/7GrandDadPGN/VapeV4ForRoblox) codebase.

[7GrandDad](https://github.com/7GrandDadPGN) - Lead maintainer of the original project
<br/>
[rce-incorporated](https://github.com/rce-incorporated/Fiu) - Luau bytecode disassembly with modifications
<br/>
[Egor Skriptunoff, boatbomber, and howmanysmall](https://devforum.roblox.com/t/open-source-hashlib/416732/1) - HashLibrary for Luau
<br/>
[Vernumerator](https://devforum.roblox.com/t/predict-projectile-ballistics-including-gravity-and-motion/1842434) - Projectile prediction for Roblox

## License

Released under CC0 1.0 Universal, see [LICENSE](./LICENSE).
