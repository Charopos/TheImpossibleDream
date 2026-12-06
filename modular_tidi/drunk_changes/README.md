### Related PRs

### Title
Drunk Changes

## Description
Reworks how drunkenness shows up in speech and on screen.

Speech: slurring randomly stretches, swaps, bolds and resizes letters; stuttering is rarer and builds up over a sentence instead of hitting nearly every consonant.

Screen, in stages:
- **Tipsy** (drunkenness 11+): a faint rosy tint.
- **Drunk** (41+): a warmer tint; the whole screen (not the HUD) wanders in a slow, irregular sway of tilt, sideways drift and bob, with double vision trailing behind the motion.
- **Hammered** (71+): stronger sway and double vision; the colour washes out and dims.
- A soft blur also fades in from drunkenness 31, reaching full strength at 81.

All tuning values are `#define`s at the top of `code/drunk_visuals.dm`.

## Proc Changes:
`code/drunkslurs.dm`:
- `/proc/drunk_slur(n)`: new, replaces `slur()` for speech.
- `/proc/new_stutter(n)`: new, replaces `stutter()` for speech.

`code/drunk_visuals.dm`:
- `/mob/living/carbon/handle_status_effects()`: override, drives the tint, blur and sway each tick.
- `/mob/living/carbon/proc/get_drunk_stage()`: new.
- `/mob/living/carbon/proc/get_drunk_filter_planes()`, `get_drunk_sway_planes()`: new, the plane masters each effect applies to.
- `/mob/living/carbon/proc/start_drunk_sway(stage)`: new, generates a random looping sway path for the stage and starts it, with double vision in step.
- `/mob/living/carbon/proc/stop_drunk_sway()`: new, eases the screen straight and fades the double vision.
- `/mob/living/carbon/proc/pause_drunk_sway(duration)`: new, holds the sway off while another screen animation plays.
- `/mob/living/carbon/freakout_hud_skew()`, `freak_out()`, `freak_out_targeted()`: overrides, pause the sway so it restarts after their zoom finishes.
- `/proc/drunk_colour_matrix(saturation, red, green, blue)`, `/proc/drunk_tint_for_stage(stage)`: new, build the tint.
- `/mob/living/carbon/proc/update_drunk_tint(stage)`: new, eases to the stage's tint.
- `/mob/living/carbon/proc/get_drunk_blur_target()`, `update_drunk_blur()`: new, ease the blur toward the drunkenness-based strength.
- `/atom/movable/screen/plane_master/proc/gets_drunk_filters()`: new, TRUE on the planes eye blur affects.
- `/atom/movable/screen/plane_master/proc/run_drunk_ghost(drinker)`: new, loops the double vision filter in step with the sway.
- `/atom/movable/screen/plane_master/proc/apply_drunk_filters(mob/mymob)`: new, re-adds the drunk filters after `backdrop()` clears them.
- `backdrop()` on the `floor`, `game_world`, `game_world_fov_hidden`, `game_world_above`, `game_world_below` and `game_world_walls` plane masters: overrides, call `apply_drunk_filters()`.

All drunk filters are added with `filters +=`, never `add_filter()`: that helper replaces the whole `filters` list and would wipe ambient occlusion and the FOV mask.

Defines:
- `DRUNK_STAGE_*`, `DRUNK_*_AT`, `DRUNK_BLUR_*`, `DRUNK_TINT_*`, `DRUNK_SWAY_*` and `DRUNK_GHOST_*`, local to `code/drunk_visuals.dm` and undefined at the end of it.

Master file additions:
- `/mob/living/carbon/var/drunk_sway_stage`
- `/mob/living/carbon/var/list/drunk_sway_frames`
- `/mob/living/carbon/var/list/drunk_ghost_frames`
- `/mob/living/carbon/var/drunk_sway_started`
- `/mob/living/carbon/var/drunk_tint_stage`
- `/mob/living/carbon/var/drunk_blur_size`

Included files that are not contained in this module:
- `code/modules/mob/living/say.dm`: `treat_message()` calls `new_stutter()` and `drunk_slur()` in place of `stutter()` and `slur()`.
- `code/modules/mob/living/carbon/life.dm`: the drunkenness block in `handle_status_effects()` no longer calls `Dizzy()` (drunkenness 41+) or `blur_eyes()` (61+); the module's sway and blur replace them.

Core edits are marked `[SURREALIS-EDIT] - DRUNK_CHANGES`.
