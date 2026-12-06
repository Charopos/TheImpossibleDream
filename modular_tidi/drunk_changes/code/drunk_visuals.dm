// Drunk screen effects, in three stages:
//  - Tipsy: a faint warm tint.
//  - Drunk: a warmer tint, plus a wandering sway of the whole screen with double vision trailing behind it.
//  - Hammered: everything stronger, and the colour starts to wash out.
// A soft blur also fades in with drunkenness, independent of the stages.
// Everything is driven from handle_status_effects() at the bottom of this file.

#define DRUNK_STAGE_SOBER 0
#define DRUNK_STAGE_TIPSY 1
#define DRUNK_STAGE_DRUNK 2
#define DRUNK_STAGE_HAMMERED 3

// ---- Tuning knobs ----

/// Drunkenness at which each stage starts.
#define DRUNK_TIPSY_AT 11
#define DRUNK_DRUNK_AT 41
#define DRUNK_HAMMERED_AT 71

/// Drunkenness at which the blur starts fading in, and where it reaches full strength.
#define DRUNK_BLUR_START 31
#define DRUNK_BLUR_FULL 81
/// Gaussian blur size at full strength. Eye blur uses 0.6 to 3 for comparison.
#define DRUNK_BLUR_MAX 1
/// How long the blur takes to ease to a new strength.
#define DRUNK_BLUR_FADE_TIME (2 SECONDS)

/// How long the colour takes to ease to a new stage's tint.
#define DRUNK_TINT_FADE_TIME (4 SECONDS)

/// Sway strength per stage. The tilt peaks at about 1.35x this (two waves stack); drift and bob are pixels.
#define DRUNK_SWAY_TILT_DRUNK 1.5
#define DRUNK_SWAY_TILT_HAMMERED 2.5
#define DRUNK_SWAY_DRIFT_DRUNK 5
#define DRUNK_SWAY_DRIFT_HAMMERED 10
#define DRUNK_SWAY_BOB_DRUNK 2
#define DRUNK_SWAY_BOB_HAMMERED 4
/// Double vision strength per stage, in pixels of motion blur.
#define DRUNK_GHOST_DRUNK 2
#define DRUNK_GHOST_HAMMERED 4

/// The sway follows a precomputed path of this many points, this many deciseconds apart.
/// 40 x 0.6s = a 24 second loop. Smaller steps are smoother but cost more animation data.
#define DRUNK_SWAY_STEPS 40
#define DRUNK_SWAY_STEP_TIME 6

// ---- State ----

/// The stage whose sway is currently running. DRUNK_STAGE_SOBER when stopped or paused.
/mob/living/carbon/var/drunk_sway_stage = DRUNK_STAGE_SOBER
/// The sway path (a list of matrices). Non-null while the sway is running or paused.
/mob/living/carbon/var/list/drunk_sway_frames
/// The double vision path, one list(x, y) per sway frame.
/mob/living/carbon/var/list/drunk_ghost_frames
/// world.time when the current sway started, so re-added filters can rejoin the loop in step.
/mob/living/carbon/var/drunk_sway_started = 0
/// The stage whose tint is currently shown.
/mob/living/carbon/var/drunk_tint_stage = DRUNK_STAGE_SOBER
/// Current size of the drunk blur filter on the game planes. 0 means no blur.
/mob/living/carbon/var/drunk_blur_size = 0

// ---- Stage ----

/mob/living/carbon/proc/get_drunk_stage()
	if(drunkenness >= DRUNK_HAMMERED_AT)
		return DRUNK_STAGE_HAMMERED
	if(drunkenness >= DRUNK_DRUNK_AT)
		return DRUNK_STAGE_DRUNK
	if(drunkenness >= DRUNK_TIPSY_AT)
		return DRUNK_STAGE_TIPSY
	return DRUNK_STAGE_SOBER

/// The plane masters that get the drunk filters (tint, blur, double vision). The same planes eye blur affects.
/mob/living/carbon/proc/get_drunk_filter_planes()
	. = list()
	if(!hud_used)
		return
	for(var/C in hud_used.plane_masters)
		var/atom/movable/screen/plane_master/plane = hud_used.plane_masters[C]
		if(plane.gets_drunk_filters())
			. += plane

/// The plane masters that sway: everything except the HUD.
/mob/living/carbon/proc/get_drunk_sway_planes()
	. = list()
	if(!hud_used)
		return
	for(var/C in hud_used.plane_masters)
		var/atom/movable/screen/plane_master/plane = hud_used.plane_masters[C]
		if(plane.plane != HUD_PLANE)
			. += plane

// ---- Sway and double vision ----

/// Builds a fresh random sway path for the stage and starts it looping. Also used to switch stages.
/mob/living/carbon/proc/start_drunk_sway(stage)
	if(!hud_used)
		return
	var/tilt = DRUNK_SWAY_TILT_DRUNK
	var/drift = DRUNK_SWAY_DRIFT_DRUNK
	var/bob = DRUNK_SWAY_BOB_DRUNK
	var/ghost = DRUNK_GHOST_DRUNK
	if(stage >= DRUNK_STAGE_HAMMERED)
		tilt = DRUNK_SWAY_TILT_HAMMERED
		drift = DRUNK_SWAY_DRIFT_HAMMERED
		bob = DRUNK_SWAY_BOB_HAMMERED
		ghost = DRUNK_GHOST_HAMMERED

	// The path is a sum of sine waves that complete 2, 5, 3 and 7 cycles per loop. Whole cycle counts
	// make the loop seamless, and because the counts share no factors the combined motion doesn't
	// visibly repeat within the loop. Random phases make every sway different.
	var/phase_tilt = rand(0, 359)
	var/phase_wobble = rand(0, 359)
	var/phase_drift = rand(0, 359)
	var/phase_bob = rand(0, 359)
	var/list/sway = list()
	var/list/ghosting = list()
	var/start_index = 1
	var/start_distance = INFINITY
	for(var/i in 0 to DRUNK_SWAY_STEPS - 1)
		var/t = 360 * i / DRUNK_SWAY_STEPS
		var/angle = tilt * (sin(2 * t + phase_tilt) + 0.35 * sin(5 * t + phase_wobble))
		var/x = drift * sin(3 * t + phase_drift)
		var/y = bob * sin(7 * t + phase_bob)
		var/matrix/frame = matrix()
		frame.Turn(angle)
		frame.Translate(x, y)
		sway += frame
		// Motion blur along the direction of travel, so the ghost image trails behind the sway.
		ghosting += list(list(-ghost * cos(3 * t + phase_drift), -ghost * 0.5 * cos(7 * t + phase_bob)))
		// Remember the point closest to straight, so the sway can ease in from there.
		var/distance = abs(angle) / tilt + abs(x) / drift + abs(y) / bob
		if(distance < start_distance)
			start_distance = distance
			start_index = i + 1
	// Rotate both paths to begin at that point.
	sway = sway.Copy(start_index) + sway.Copy(1, start_index)
	ghosting = ghosting.Copy(start_index) + ghosting.Copy(1, start_index)

	drunk_sway_stage = stage
	drunk_sway_frames = sway
	drunk_ghost_frames = ghosting
	drunk_sway_started = world.time

	for(var/atom/movable/screen/plane_master/plane as anything in get_drunk_sway_planes())
		// Linear steps between closely spaced points of a smooth path: the motion never stops or snaps.
		animate(plane, transform = sway[1], time = DRUNK_SWAY_STEP_TIME, loop = -1)
		for(var/i in 2 to length(sway))
			animate(transform = sway[i], time = DRUNK_SWAY_STEP_TIME)
	for(var/atom/movable/screen/plane_master/plane as anything in get_drunk_filter_planes())
		plane.run_drunk_ghost(src)

/// Eases the screen back to straight and fades out the double vision.
/mob/living/carbon/proc/stop_drunk_sway()
	if(!drunk_sway_frames)
		return
	drunk_sway_stage = DRUNK_STAGE_SOBER
	drunk_sway_frames = null
	drunk_ghost_frames = null
	for(var/atom/movable/screen/plane_master/plane as anything in get_drunk_sway_planes())
		animate(plane, transform = matrix(), time = 2 SECONDS, easing = SINE_EASING)
	for(var/atom/movable/screen/plane_master/plane as anything in get_drunk_filter_planes())
		if(plane.filters["drunk_ghost"])
			animate(plane.filters["drunk_ghost"], x = 0, y = 0, time = 2 SECONDS, easing = SINE_EASING)

/// Called when another effect has just overwritten the sway animation. Marks the sway as stopped
/// and holds it off until that effect has finished, then handle_status_effects() restarts it.
/mob/living/carbon/proc/pause_drunk_sway(duration)
	if(drunk_sway_stage == DRUNK_STAGE_SOBER)
		return
	drunk_sway_stage = DRUNK_STAGE_SOBER
	mob_timers["drunk_sway_resume"] = world.time + duration

// These three all animate the plane masters' transform, which replaces the sway loop.
// Each ends with the screen back at straight, so the sway can restart smoothly from there.
/mob/living/carbon/freakout_hud_skew()
	. = ..()
	if(hud_used)
		pause_drunk_sway(4 SECONDS)

/mob/living/carbon/freak_out()
	. = ..()
	if(hud_used && mob_timers["freakout"] == world.time) // only if it actually went off, not on cooldown
		pause_drunk_sway(4 SECONDS)

/mob/living/carbon/freak_out_targeted(mob/target)
	. = ..()
	if(hud_used && mob_timers["freakout"] == world.time)
		pause_drunk_sway(5 SECONDS)

// ---- Tint ----

/// A colour matrix that sets saturation, then scales the red, green and blue output.
/proc/drunk_colour_matrix(saturation, red, green, blue)
	var/inverse = 1 - saturation
	var/lum_r = 0.3086 * inverse
	var/lum_g = 0.6094 * inverse
	var/lum_b = 0.0820 * inverse
	return list(
		(lum_r + saturation) * red, lum_r * green, lum_r * blue,
		lum_g * red, (lum_g + saturation) * green, lum_g * blue,
		lum_b * red, lum_b * green, (lum_b + saturation) * blue,
		0, 0, 0,
	)

/proc/drunk_tint_for_stage(stage)
	switch(stage)
		if(DRUNK_STAGE_TIPSY)
			return drunk_colour_matrix(1.1, 1.05, 1, 0.95) // a touch rosy
		if(DRUNK_STAGE_DRUNK)
			return drunk_colour_matrix(1.2, 1.1, 1, 0.9) // warm and rich
		if(DRUNK_STAGE_HAMMERED)
			return drunk_colour_matrix(0.7, 1, 0.92, 0.85) // washed out and dim
	return drunk_colour_matrix(1, 1, 1, 1) // unchanged

/// Eases the game planes' colour to the stage's tint.
/mob/living/carbon/proc/update_drunk_tint(stage)
	if(stage == drunk_tint_stage)
		return
	drunk_tint_stage = stage
	var/list/target = drunk_tint_for_stage(stage)
	for(var/atom/movable/screen/plane_master/plane as anything in get_drunk_filter_planes())
		if(!plane.filters["drunk_tint"])
			plane.filters += filter(type = "color", color = drunk_tint_for_stage(DRUNK_STAGE_SOBER), name = "drunk_tint")
		animate(plane.filters["drunk_tint"], color = target, time = DRUNK_TINT_FADE_TIME, easing = SINE_EASING)

// ---- Blur ----

/// The blur strength the mob's current drunkenness calls for.
/mob/living/carbon/proc/get_drunk_blur_target()
	if(drunkenness < DRUNK_BLUR_START)
		return 0
	var/strength = min((drunkenness - DRUNK_BLUR_START) / (DRUNK_BLUR_FULL - DRUNK_BLUR_START), 1)
	return round(strength * DRUNK_BLUR_MAX, 0.05) // rounded so tiny changes don't re-animate every tick

/// Eases the drunk blur on the game planes toward the strength current drunkenness calls for.
/mob/living/carbon/proc/update_drunk_blur()
	var/target = get_drunk_blur_target()
	if(target == drunk_blur_size)
		return
	var/old_size = drunk_blur_size
	drunk_blur_size = target
	for(var/atom/movable/screen/plane_master/plane as anything in get_drunk_filter_planes())
		if(!plane.filters["drunk_blur"])
			plane.filters += filter(type = "blur", size = old_size, name = "drunk_blur")
		animate(plane.filters["drunk_blur"], size = target, time = DRUNK_BLUR_FADE_TIME, easing = SINE_EASING)

// ---- Plane masters ----
// All drunk filters are added straight onto `filters`, never with add_filter(). That helper replaces
// the whole `filters` list with only the filters it added itself, which wipes the ambient occlusion,
// eye blur and field-of-view mask that the backdrop() procs put on with `filters +=`.

/// Whether this plane master gets the drunk filters.
/atom/movable/screen/plane_master/proc/gets_drunk_filters()
	return FALSE

/// Adds the double vision filter if needed and loops it along the drinker's ghost path, in step with the sway.
/atom/movable/screen/plane_master/proc/run_drunk_ghost(mob/living/carbon/drinker)
	var/list/frames = drinker.drunk_ghost_frames
	var/count = length(frames)
	if(!count)
		return
	if(!filters["drunk_ghost"])
		filters += filter(type = "motion_blur", x = 0, y = 0, name = "drunk_ghost")
	var/ghost = filters["drunk_ghost"]
	// If the sway has been running a while (the filter was wiped and re-added), rejoin it at the right point.
	var/offset = round((world.time - drinker.drunk_sway_started) / DRUNK_SWAY_STEP_TIME) % count
	for(var/i in 1 to count)
		var/list/frame = frames[((offset + i - 1) % count) + 1]
		if(i == 1)
			animate(ghost, x = frame[1], y = frame[2], time = DRUNK_SWAY_STEP_TIME, loop = -1)
		else
			animate(x = frame[1], y = frame[2], time = DRUNK_SWAY_STEP_TIME)

/// Re-adds the drunk filters after backdrop() has wiped this plane master's filters.
/atom/movable/screen/plane_master/proc/apply_drunk_filters(mob/mymob)
	if(!iscarbon(mymob))
		return
	var/mob/living/carbon/drinker = mymob
	if(drinker.drunk_tint_stage != DRUNK_STAGE_SOBER && !filters["drunk_tint"])
		filters += filter(type = "color", color = drunk_tint_for_stage(drinker.drunk_tint_stage), name = "drunk_tint")
	if(drinker.drunk_blur_size > 0 && !filters["drunk_blur"])
		filters += filter(type = "blur", size = drinker.drunk_blur_size, name = "drunk_blur")
	if(drinker.drunk_ghost_frames)
		run_drunk_ghost(drinker)

/atom/movable/screen/plane_master/floor/gets_drunk_filters()
	return TRUE

/atom/movable/screen/plane_master/floor/backdrop(mob/mymob)
	. = ..()
	apply_drunk_filters(mymob)

/atom/movable/screen/plane_master/game_world/gets_drunk_filters()
	return TRUE

/atom/movable/screen/plane_master/game_world/backdrop(mob/mymob)
	. = ..()
	apply_drunk_filters(mymob)

/atom/movable/screen/plane_master/game_world_fov_hidden/gets_drunk_filters()
	return TRUE

/atom/movable/screen/plane_master/game_world_fov_hidden/backdrop(mob/mymob)
	. = ..()
	apply_drunk_filters(mymob)

/atom/movable/screen/plane_master/game_world_above/gets_drunk_filters()
	return TRUE

/atom/movable/screen/plane_master/game_world_above/backdrop(mob/mymob)
	. = ..()
	apply_drunk_filters(mymob)

/atom/movable/screen/plane_master/game_world_below/gets_drunk_filters()
	return TRUE

/atom/movable/screen/plane_master/game_world_below/backdrop(mob/mymob)
	. = ..()
	apply_drunk_filters(mymob)

/atom/movable/screen/plane_master/game_world_walls/gets_drunk_filters()
	return TRUE

/atom/movable/screen/plane_master/game_world_walls/backdrop(mob/mymob)
	. = ..()
	apply_drunk_filters(mymob)

// ---- Driver ----

/mob/living/carbon/handle_status_effects()
	. = ..()
	var/stage = get_drunk_stage()
	update_drunk_tint(stage)
	update_drunk_blur()
	// Motion only while awake and at least properly drunk.
	var/motion_stage = (stat == CONSCIOUS && stage >= DRUNK_STAGE_DRUNK) ? stage : DRUNK_STAGE_SOBER
	if(motion_stage == DRUNK_STAGE_SOBER)
		stop_drunk_sway()
	else if(motion_stage != drunk_sway_stage && world.time >= mob_timers["drunk_sway_resume"])
		start_drunk_sway(motion_stage)

#undef DRUNK_STAGE_SOBER
#undef DRUNK_STAGE_TIPSY
#undef DRUNK_STAGE_DRUNK
#undef DRUNK_STAGE_HAMMERED
#undef DRUNK_TIPSY_AT
#undef DRUNK_DRUNK_AT
#undef DRUNK_HAMMERED_AT
#undef DRUNK_BLUR_START
#undef DRUNK_BLUR_FULL
#undef DRUNK_BLUR_MAX
#undef DRUNK_BLUR_FADE_TIME
#undef DRUNK_TINT_FADE_TIME
#undef DRUNK_SWAY_TILT_DRUNK
#undef DRUNK_SWAY_TILT_HAMMERED
#undef DRUNK_SWAY_DRIFT_DRUNK
#undef DRUNK_SWAY_DRIFT_HAMMERED
#undef DRUNK_SWAY_BOB_DRUNK
#undef DRUNK_SWAY_BOB_HAMMERED
#undef DRUNK_GHOST_DRUNK
#undef DRUNK_GHOST_HAMMERED
#undef DRUNK_SWAY_STEPS
#undef DRUNK_SWAY_STEP_TIME
