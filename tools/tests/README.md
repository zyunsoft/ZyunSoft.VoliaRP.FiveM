# Player presentation regression tests

Run from the repository root using Lua 5.3+:

```sh
lua tools/tests/appearance-styles.lua
lua tools/tests/character-appearance.lua
lua tools/tests/loadscreen.lua
```

If Lua is unavailable, replace `lua` with `npx --yes --package fengari-node-cli fengari`.

The tests load the actual resource modules with mocked FiveM natives. They cover
manifest initialization, native and collection hairstyles, overlay isolation,
complete owner snapshots, stale revisions, failure recovery, equipped clothing,
spawn readiness and loadscreen/NUI acknowledgement ordering.

They do not verify rendering or GTA asset availability inside a running game.

## Character creation controls

Run with Node.js 22.13 or newer:

```sh
node tools/tests/character-creation.cjs
```

This loads the actual TypeScript controller with mocked NUI transport and camera scheduling.
It checks mutually exclusive modals, linked inheritance, numeric steps, overlay opacity,
and cancellation of pending edits when a character snapshot arrives or the screen closes.
It does not verify browser layout or GTA rendering.
