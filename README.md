# T1-Skiing Spike Prototype (OpenMW 0.50.0)

Research spike mod to test whether Tribes 1-style skiing feel is achievable in OpenMW 0.50.0 (Lua API rev 97).

## Install

1. Copy this mod folder into your OpenMW data path.
2. Enable the scripts by adding `t1ski.omwscripts` in the OpenMW launcher/content list.
3. Start vanilla Morrowind content in OpenMW 0.50.0.

## Bind controls

In OpenMW input settings, bind custom action:

- `T1Ski: Ski` (`t1ski:ski`) → hold to ski

Default is unbound on purpose.

Debug key:

- `F8` toggles Strategy A/B at runtime.

## Strategies

- **A (intent-driven):** writes `self.controls.movement/sideMovement` plus speed/athletics inflation.
- **B (position-driven):** sends global teleport events each frame.

## Where to test

- Long downhill slopes (Foyada Mamaea, Ghostgate descent).
- Avoid water during tests.

## Known spike limitations

- No custom animations (running pose is expected).
- No fall damage handling.
- No water/swimming support.
- No NPC collision handling.
- No mod compatibility layer.
