# T1Ski Empirical Test Script

## Preconditions
- OpenMW 0.50.0 stable
- Lua API revision 97
- Vanilla Morrowind data
- `t1ski.omwscripts` enabled
- Ski action bound by player

## Tests

1. **Load smoke test**
   - Start game.
   - Expect console: `T1Ski loaded (global)` and `T1Ski loaded (player)`.

2. **Flat dead-start**
   - Stand on flat ground, hold ski.
   - Expected: near-zero motion, velocity clamped at low values.

3. **Downhill acceleration**
   - Move to a clear slope, hold ski.
   - Expected: downhill acceleration, velocity rising.

4. **Momentum on flat transition**
   - Build speed on slope, continue onto flatter area while still holding ski.
   - Expected: momentum mostly preserved (Strategy A may bleed/cap sooner than B).

5. **Strategy toggle comparison**
   - Press F8 to switch A/B.
   - Run same slope line with each strategy.
   - Compare top speed, responsiveness/latency, and feel.

6. **Wind-down release**
   - Release ski while moving quickly.
   - Expected: ~0.5s decay instead of instant snap-stop.

7. **Cleanup safety**
   - While skiing, quicksave + quickload.
   - Expected after load: movement controls restored, camera zoom/headbob restored, no stuck overrides.

## Debug telemetry (every ~10 frames while skiing)
- Active strategy
- Velocity magnitude (u/s)
- Grounded yes/no
- Slope angle from normal.z
- Strategy B per-frame teleport delta

## Honesty log template
If an API call fails in-engine, record here and stop progression:
- API:
- Symptom:
- Repro steps:
- Build/date:
- Notes:
