# Dock Interface Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (or subagent-driven-development) to implement this plan task by task.

**Goal:** Replace the main window with a bottom dock and modernise the floating windows of the `new` GUI.

**Architecture:** A new `components/Dock.lua` is a view over the existing `GUIButton` objects, so save data and the game-facing API do not change. The main window stays in memory, hidden, and is shown only as the host of the Settings and Overlays panels.

**Tech Stack:** Luau, Roblox UI, VapeBundler (GitHub Actions builds `dist/` on push to `main`).

**Spec:** `docs/superpowers/specs/2026-11-29-dock-interface-design.md`

## Global Constraints
- Edit `src/guis/new` only; never hand-edit `dist/`.
- No new image assets.
- Every animation goes through `motion` and does nothing visual when `motion:IsEnabled()` is false (the end state is still applied).
- Never reference a `local` before its declaration; read `Visible` only on `GuiObject`s.
- Saved profile format is unchanged. `vape.Categories.*` and every `Create*` method keep their signatures.
- No Luau interpreter or Studio available: there are no automated tests. Each task is verified by the author in game.

**Shared verification (end of every task):** commit, ask before pushing, push, wait for the Build action to succeed, `git pull --ff-only`, confirm the change is in `dist/guis/new.lua`, then the author checks: no red lines in F9, plus the task's checklist.

## Review Focus
1. An existing profile (open categories, positions, enabled modules) must load identically.
2. Clicking a dock icon quickly several times must leave the window state matching the icon.
3. A window must have the correct height after its open animation (list sizes are measured while scaled).
4. Closing the menu or saving during an entrance animation must not store a shifted or half-scaled window.
5. "Interface animations" off: everything opens, closes and toggles instantly and correctly.

---

### Task 1: Track running tweens

**Files:** Modify `src/guis/new/libraries/tween.lua`

**Interfaces:** Produces working `tween:Tween(obj, info, goal, index)` and `tween:Cancel(obj, index)`; signatures unchanged.

- [ ] The metatable `__index` stores the table it creates (`rawset`) instead of returning a new one each access.
- [ ] The `Completed` handler clears `index[obj]` only if it still holds that same tween (a cancelled tween must not erase its replacement).
- [ ] Shared verification. Checklist: toggle one module on and off very fast; its final colour matches its state. Change the GUI colour; enabled toggles follow.

### Task 2: Functional dock

**Files:**
- Create: `src/guis/new/components/Dock.lua`
- Modify: `init.lua` (create it right after `components.GUI({})`), `components/GUI.lua`, `components/GUIButton.lua`, `components/CategoryList.lua`, `components/OverlayBar.lua`

**Interfaces:**
- `vape.Dock = components.Dock()`; it is NOT stored in `vape.Categories` (Save, Load and Sort iterate that table).
- `vape.Dock:Add(name: string, icon: string, iconSize: UDim2, onClick: () -> (), window: GuiObject?) -> TextButton`
- `GUIButton` calls `Add` when `props.Window` is set, with `onClick` = `component:Toggle()`. The active state follows `window:GetPropertyChangedSignal('Visible')`, so profile loading updates it too.
- `CategoryList` passes its `props.Icon`/`props.Size` as new `DockIcon`/`DockSize` props.
- Produces `vape.Categories.Main:JoinDiscord()` and `vape.Overlays:Open()` (existing click bodies moved into methods).

- [ ] Dock: child of `clickgui`, anchor (0.5, 1), position `UDim2.new(0.5, 0, 1, -48)` (above the banner), blur, corner and stroke like the windows, horizontal list. Items 40x40, accent pill and dot when active, name label shown on hover and under open items.
- [ ] Order: logo, categories, divider, Friends, Profiles, Targets, divider, Overlays, Search, Settings, Discord. Use `LayoutOrder`, so game-added categories land with the categories.
- [ ] Main window `Visible = false`. Settings shows it plus `Settings.Object`; Overlays shows it plus `vape.Overlays:Open()`. It hides again when that panel closes.
- [ ] Search calls `CaptureFocus()` on the search bar's TextBox.
- [ ] Dock wider than the screen: it becomes a horizontal `ScrollingFrame` clamped to screen width minus 12.
- [ ] Shared verification. Checklist: every dock item works; reopen the script and the same windows are open; Settings sub-panes and Overlays close cleanly; Sort GUI and Reset positions work; Review Focus 1 and 2.

### Task 3: New window and module style

**Files:** Modify `components/Category.lua`, `components/Module.lua`, `components/CategoryList.lua`

**Interfaces:** Produces `category:UpdateCount()` (header label `enabled/total`, counting `vape.Modules` whose `Category` is the category name), called from `Module` on create, toggle and removal.

- [ ] Header: icon, name, counter; softer shadow; the same corner and stroke on both window types.
- [ ] Module row: a 26x14 switch left of the dots. Enabled rows use `uipallet.Main:Lerp(accent, 0.16)` with `uipallet.Text`, replacing the full accent fill. Gradient rainbow mode lerps both gradient keypoints the same way.
- [ ] The keybind chip sits left of the switch and never overlaps it; long module names truncate.
- [ ] Friends/Targets/Profiles: readable placeholder colour (`color.Dark(uipallet.Main, 0.4)`; it is near-invisible today).
- [ ] Shared verification. Checklist: toggles by click and keybind; right-click and dots open options; edit-hidden-modules mode; custom colour and each rainbow mode; counter matches.

### Task 4: Effects and animations

**Files:** Modify `libraries/tween.lua` (the `motion` helpers live there), `components/Dock.lua`, `GUIButton.lua`, `Module.lua`, `Category.lua`, `base.lua` (drag handler), `init.lua` (`playEntrance`)

**Interfaces:**
- `motion:Show(window: GuiObject, visible: boolean)`: spring from scale 0.85 on open; shrink then hide on close. A later call cancels an earlier pending hide. `GUIButton` uses it instead of setting `Visible`. A window being hidden reports closed to the dock at once.
- `motion:Ripple(button: GuiButton, color: Color3)`: expanding fading circle from the pointer, destroys itself.

- [ ] Menu open: dock slides up, windows cascade (extend `playEntrance`).
- [ ] Dock hover: item `UIScale` 1.25, immediate neighbours 1.1, lifted 5 px.
- [ ] Window open/close via `Show`; module rows appear staggered (scale, not position: a list layout owns position).
- [ ] Toggle: `Ripple`, spring knob, counter pop. Drag: window scale 1.02 while held.
- [ ] Module options unfold by tweening height with `ClipsDescendants`.
- [ ] Shared verification. Checklist: Review Focus 2 to 5.

### Task 5: Finishing

- [ ] Mobile or narrow window: dock fits and scrolls; hold-to-create-bind still works.
- [ ] Dock accent follows custom colour and rainbow (`vape.Dock.Color(hue, sat, val, isRainbow)` called from the main window's `Color`).
- [ ] GUI scale setting at its minimum and maximum.
- [ ] Shared verification. Checklist: the whole Review Focus list once more.
