# VanaRange

A target distance HUD for Ashita v4 and HorizonXI. Follow your equipped gear, see your distance in yalms, and adjust the preferred band for each profile.

## Install

Extract the release ZIP beside Ashita-cli.exe. The entry point should be `addons/vanarange/vanarange.lua`. For manual installs copy the four root Lua files into that folder. VanaClock and VanaList are optional.

1. Run `/addon load vanarange`, then `/vr`.
2. Enable **Preview with sample distance**. Select a sample profile and move the distance slider. The Demo label distinguishes this from a live reading. Closing settings ends preview.
3. Drag the unlocked HUD to place it. Right-click it to reopen settings. Locking makes it click-through. Use `/vr` to access settings when locked or without a target.
4. To load automatically, add `/addon load vanarange` to your Ashita startup script.

## Reading the gauge

The marker shows the current distance along the track. The highlighted interval is the selected profile's preferred band. Standard shows the profile, distance, status and boundaries. Compact shows the track and distance. Minimal shows a colored distance. You can hide individual labels, resize the track, change colors and opacity, or disable smoothing.

Green marks the sweet spot, including both endpoints. Yellow means too close or too far for the sweet spot but still within range. Red means beyond the [HorizonXI ranged attack limit](https://horizonffxi.wiki/Distance) of 25 yalms, even if a custom band extends farther. In Compact with distance hidden, the marker carries the status color. Changing **Scale end** only changes the gauge.

The default scale runs from zero to 25 yalms. The scale expands if the upper boundary exceeds the configured scale end. The marker stops at the edge while the number continues. Status uses the full distance before rounding and changes immediately at either boundary. Smoothing only affects marker movement within the same state.

### Starting profiles

| Profile | Minimum | Maximum |
| --- | ---: | ---: |
| Bow | 7.5 | 10.5 |
| Crossbow | 6.0 | 10.0 |
| Gun | 4.5 | 5.5 |
| Throwing | 0.0 | 1.0 |

These are estimates from the historical 100% samples in the [HorizonXI distance table](https://horizonffxi.wiki/Distance). The throwing column has just one such sample at 1 yalm, so its lower limit is assumed. Exact post-rebase boundaries remain unverified. VanaRange uses the same raw target distance as Ashita Distance. It does not apply target-size corrections or predict accuracy, attack or damage.

Open **Ranges** to change either endpoint in 0.1-yalm increments. Moving one past the other moves the opposite endpoint to preserve a nonempty band. **Default** resets one profile. Under **Colors**, click the swatch for Current, Original and Default. Original returns to the color at popup open.

## Automatic profiles

VanaRange checks the range and ammo slots about ten times per second and caches resource lookups until item IDs change. The default swap delay is 250 ms after a new profile is observed. Set it to zero for immediate changes at the next poll.

Archery maps to Bow. Throwing can be detected in the range slot or in ammo with an empty range slot. Crossbows and guns share Marksmanship, so VanaRange checks a local item ID table first and uses known ammo as an estimate for unlisted Marksmanship items. The table covers common items and may miss server-specific equipment. It uses item identifiers cross-checked against [FFXI item data](https://github.com/LandSandBoat/server/blob/base/sql/item_weapon.sql). No online lookup is needed.

**Equipment** shows the detected item IDs and how the profile was chosen. Select a profile for the equipped item to save a per-character exception. Select Automatic for that same item to remove it. A manual global profile takes precedence over all item rules. Unmatched gear shows a neutral distance by default. Enable **Hide when no profile matches** to suppress it. The live HUD disappears without a target.

## Commands

Both `/vr` and `/vanarange` accept these commands.

| Example | Action |
| --- | --- |
| `/vr` | Toggle settings |
| `/vr auto` | Follow equipment and per-item overrides |
| `/vr bow`, `/vr crossbow`, `/vr gun`, `/vr throwing` | Force a profile |
| `/vr status` | Print current equipment IDs, skill, detection source and selection |
| `/vr show`, `/vr hide` | Toggle HUD visibility |
| `/vr lock`, `/vr unlock` | Toggle click-through mode |
| `/vr resetpos` | Show the HUD at its starting position |
| `/vr help` | List commands |

Settings are stored per character by Ashita. Preview settings are temporary.

## Development

Run `luajit tests/run.lua` from the project root. The suite uses mocked Ashita and ImGui calls. For live testing compare the reading against Distance, try gear swaps with and without ammo, check /vr status, and confirm position and overrides survive a reload. Verify the map, chat, cutscene and zoning rules in the client.

Pushing a version tag such as `v1.0.0` runs the tests and packages a GitHub release under `addons/vanarange/`.
