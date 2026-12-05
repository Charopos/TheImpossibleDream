/obj/item/bodypart/proc/has_rotten_flesh()
	var/datum/wound/infection/infection = has_wound(/datum/wound/infection)
	return !skeletonized && infection?.infection_stage == INFECTION_STAGE_NECROTIC

/obj/item/bodypart/proc/strip_rotten_flesh()
	if(!has_rotten_flesh())
		return FALSE
	var/datum/wound/infection/infection = has_wound(/datum/wound/infection)
	infection.advance_to(INFECTION_STAGE_SKELETAL)
	update_limb()
	update_disabled()
	owner?.update_body()
	return TRUE

/obj/item/bodypart/proc/rot_festering_flesh()
	var/datum/wound/infection/infection = has_wound(/datum/wound/infection)
	if(infection?.infection_stage != INFECTION_STAGE_FESTERING)
		return FALSE
	infection.advance_stage()
	return TRUE

/mob/living/proc/vermin_strip_rot()
	return FALSE

/mob/living/carbon/vermin_strip_rot()
	if(stat != DEAD)
		return FALSE
	var/stripped = 0
	for(var/obj/item/bodypart/part as anything in bodyparts)
		if(part.strip_rotten_flesh())
			stripped++
	if(stripped)
		visible_message(span_necrosis("The vermin devour the rotten flesh of [src] down to the bone!"))
	return stripped

/datum/surgery_step/excise_rot
	name = "excise rotten flesh"
	implements = list(
		TOOL_SCALPEL = 80,
		TOOL_SHARP = 50,
	)
	possible_locs = list(
		BODY_ZONE_R_ARM,
		BODY_ZONE_L_ARM,
		BODY_ZONE_R_LEG,
		BODY_ZONE_L_LEG,
	)
	target_mobtypes = list(/mob/living/carbon/human)
	time = 8 SECONDS
	surgery_flags = SURGERY_INCISED
	surgery_flags_blocked = SURGERY_CONSTRUCT
	skill_min = SKILL_LEVEL_APPRENTICE
	skill_median = SKILL_LEVEL_JOURNEYMAN
	preop_sound = 'sound/surgery/scalpel1.ogg'
	success_sound = 'sound/foley/sewflesh.ogg'

/datum/surgery_step/excise_rot/validate_bodypart(mob/user, mob/living/carbon/target, obj/item/bodypart/bodypart, target_zone)
	. = ..()
	if(!.)
		return
	return bodypart.has_rotten_flesh()

/datum/surgery_step/excise_rot/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	display_results(user, target, span_notice("I begin to cut the rotten flesh from [target]'s [parse_zone(target_zone)]..."),
		span_notice("[user] begins to cut the rotten flesh from [target]'s [parse_zone(target_zone)]."),
		span_notice("[user] begins to cut at [target]'s [parse_zone(target_zone)]."))
	return TRUE

/datum/surgery_step/excise_rot/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	var/mob/living/carbon/carbon_target = target
	var/obj/item/bodypart/part = carbon_target.get_bodypart(check_zone(target_zone))
	if(!part?.strip_rotten_flesh())
		return FALSE
	display_results(user, target, span_notice("I cut the rotten flesh away from [target]'s [part.name], down to the bone."),
		span_notice("[user] cuts the rotten flesh away from [target]'s [part.name], down to the bone."),
		span_notice("[user] cuts away at [target]'s [part.name]."))
	if(target.stat != DEAD && !HAS_TRAIT(target, TRAIT_NOPAIN) && !target.has_status_effect(/datum/status_effect/buff/ozium))
		target.emote("scream")
	return TRUE

/obj/item/bodypart/proc/miracle_regrow_flesh()
	if(!skeletonized || !owner || (owner.mob_biotypes & MOB_UNDEAD))
		return FALSE
	var/datum/wound/infection/infection = has_wound(/datum/wound/infection)
	if(!infection || infection.infection_stage < INFECTION_STAGE_SKELETAL)
		return FALSE
	var/datum/wound/flesh_graft/graft = has_wound(/datum/wound/flesh_graft)
	if(graft)
		qdel(graft)
	cure_rot()
	update_limb()
	update_disabled()
	owner.update_body()
	owner.visible_message(span_green("Fresh flesh knits itself over the bare bone of [owner]'s [name]!"))
	return TRUE

/obj/item/bodypart/proc/miracle_restore_limb()
	. = miracle_regrow_flesh()
	if(!owner)
		return
	if(!skeletonized && has_wound(/datum/wound/infection) && !(owner.mob_biotypes & MOB_UNDEAD))
		cure_rot()
		update_limb()
		update_disabled()
		owner.update_body()
		owner.visible_message(span_green("The rot in [owner]'s [name] withers away!"))
		. = TRUE
	for(var/obj/item/organ/organ as anything in owner.internal_organs)
		if(check_zone(organ.zone) != body_zone || !organ.damage)
			continue
		organ.setOrganDamage(0)
		. = TRUE
