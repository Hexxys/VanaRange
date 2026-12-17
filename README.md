# VanaRange

A target distance HUD for Ashita v4 and HorizonXI. Follow your equipped gear, see your distance in yalms, and adjust the preferred band for each profile.

## Install

Extract the release ZIP beside Ashita-cli.exe. The entry point should be `addons/vanarange/vanarange.lua`. For manual installs copy the five root Lua files into that folder. VanaClock and VanaList are optional.

1. Run `/addon load vanarange`, then `/vr`.
2. Enable **Preview with sample distance**. Select a sample profile and move the distance slider. The Demo label distinguishes this from a live reading. Closing settings ends preview.
3. Drag the unlocked HUD to place it. Right-click it to reopen settings. Locking makes it click-through. Use `/vr` to access settings when locked or without a target.
4. To load automatically, add `/addon load vanarange` to your Ashita startup script.

## Reading the gauge

The marker shows the current distance along the track. The highlighted interval is the selected profile's preferred band. Standard shows the profile, distance, status and boundaries. Compact shows the track and distance. Minimal shows a colored distance. You can hide individual labels, resize the track, change colors and opacity, or disable smoothing.

Green marks the sweet spot, including both endpoints. Yellow means too close or too far for the sweet spot but still within range. Red means beyond the configured maximum, which defaults to the [HorizonXI ranged attack limit](https://horizonffxi.wiki/Distance) of 25 yalms, even if a custom band extends farther. In Compact with distance hidden, the marker carries the status color. Changing **Scale end** only changes the gauge.

The default scale runs from zero to 25 yalms. The scale expands if the upper boundary exceeds the configured scale end. The marker stops at the edge while the number continues. Status uses the full distance before rounding and changes immediately at either boundary. Smoothing only affects marker movement within the same state.

## Target actions

Open **/vr > Actions**. Leave **Target indicators** off for the original smooth gauge and sweet spot. Choose **Rows** to display each action's name, maximum and In/Out status. **Ticks** puts labeled marks on the gauge and stacks nearby labels. The gauge expands to fit the farthest enabled tick. Minimal has no gauge and uses rows instead. Green means within that action's maximum, even when the sweet spot readout is yellow.

| Tick | Action | Default maximum |
| --- | --- | ---: |
| RA | [Ranged attack](https://horizonffxi.wiki/Distance) | 25 y |
| QD | [Quick Draw](https://horizonffxi.wiki/Quick_Draw) | 22 y |
| EES | [Eagle Eye Shot](https://horizonffxi.wiki/Eagle_Eye_Shot) | 20 y |
| MA | [Most targeted player spells](https://horizonffxi.wiki/Distance) | 21.8 y |
| Pro / Pet / Req | [Provoke, pet commands, Requiem](https://horizonffxi.wiki/Distance) | 16.8 y |

Pick **Edit action** to change its maximum or job filter. **Auto** checks the listed jobs against your main and support jobs. You can also pick a single job, Always or Off. Four custom slots (C1 through C4) accept a name, maximum and filter. The Ranged attack maximum also sets the sweet spot HUD's red cutoff, even with indicators off.

These are configurable distance estimates. They do not check level, learned abilities, recasts, line of sight or server eligibility. Individual spells and weapon skills can differ. Use a custom slot for a known exception.

## Party coverage

Open **/vr > Party**. The panel starts off. **Auto** follows COR or BRD, preferring the main job when both match. Choose **Phantom Roll**, **Songs** or **Custom** to force one radius. Drag the party panel separately from the target gauge. Lock and hide settings apply to both.

* [Phantom Roll](https://horizonffxi.wiki/Phantom_Roll) starts at 8 yalms or 16 with [Luzaf's Ring](https://www.ffxiah.com/item/15810/luzafs-ring) in either ring slot. Force the ring setting on or off if you swap gear for rolls.
* [Songs](https://horizonffxi.wiki/Distance) default to 10 yalms for voice and wind. Equipping a string instrument selects a separate estimate starting at 10. Set it for the song and skill you use.
* The panel lists up to five other party members in party order with job, name, distance and In/Out. Unknown means no trustworthy local reading, including members in another zone. The live panel hides when solo. It works without a target and does not change your selection.

To position the panel solo, enable **Preview with sample distance** with Party coverage set to any mode except Off. Use `/vr unlock` and drag the **Demo** party panel. The preview uses your radius and filters, with a sample Phantom Roll in Auto when neither job is COR or BRD. Closing settings restores live readings and keeps the position. Use `/vr lock` to lock both panels again.

**Hide out of range** removes members known to be beyond the selected radius. **Hide unknown** removes members without a reliable distance. Both default to off. Enable both to show only confirmed in-range readings. The panel disappears when no rows remain and returns automatically when someone qualifies.

Coverage is an estimate at your current position. Check both intended recipients and anyone you want to exclude before using a buff. Movement, latency and equipment swaps can change the result.

## Starting profiles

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

**Equipment** shows the detected item IDs and how the profile was chosen. Select a profile for the equipped item to save a per-character exception. Select Automatic for that same item to remove it. A manual global profile takes precedence over all item rules. Unmatched gear shows a neutral distance by default. Enable **Hide when no profile matches** to suppress it. The target HUD disappears without a target. Matched action indicators can still show on a neutral gauge when no weapon profile matches.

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
| `/vr resetpos` | Show both HUDs at their starting positions |
| `/vr help` | List commands |

Settings are stored per character by Ashita. Preview settings are temporary.

## Development

Run `luajit tests/run.lua` from the project root. The suite uses mocked Ashita and ImGui calls. For live testing compare the reading against Distance, try gear swaps with and without ammo, check /vr status, and confirm position and overrides survive a reload. Verify the map, chat, cutscene and zoning rules in the client.

Pushing a version tag such as `v1.1.0` runs the tests and packages a GitHub release under `addons/vanarange/`.
