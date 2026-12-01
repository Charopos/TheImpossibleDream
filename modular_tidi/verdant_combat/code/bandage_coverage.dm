/datum/wound
	var/bandaged_over = FALSE

/obj/item/natural/cloth
	var/rancid = FALSE
	var/rancid_progress = 0
	var/last_soak_tick = 0
	var/rancid_infection_due = 0

/obj/item/natural/cloth/wash_act()
	. = ..()
	clear_rancid()

/obj/item/natural/cloth/proc/clear_rancid()
	rancid_progress = 0
	last_soak_tick = 0
	rancid_infection_due = 0
	if(!rancid)
		return
	rancid = FALSE
	name = initial(name)

/obj/item/natural/cloth/proc/turn_rancid()
	rancid = TRUE
	name = "rancid [initial(name)]"

/obj/item/bodypart/proc/has_open_bleed()
	for(var/datum/wound/wound as anything in wounds)
		if(wound.bleed_rate > 0 && !wound.is_hidden_bleed())
			return TRUE
	return FALSE

/obj/item/bodypart/proc/can_catch_bandage_infection()
	if(!owner || HAS_TRAIT(owner, TRAIT_NOMETABOLISM) || HAS_TRAIT(owner, TRAIT_DEADITE) || HAS_TRAIT(owner, TRAIT_ROTMAN))
		return FALSE
	return !has_wound(/datum/wound/infection)

/obj/item/bodypart/proc/resists_bandage_infection()
	return rand(1, 20) + STAT_MOD(owner.STACON) >= BANDAGE_INFECTION_DC

/obj/item/bodypart/proc/on_bandage_applied(obj/item/natural/cloth/cloth)
	if(!istype(cloth))
		return
	cloth.rancid_infection_due = 0
	cloth.last_soak_tick = 0
	if(!HAS_BLOOD_DNA(cloth) && !cloth.rancid)
		return
	if(!has_open_bleed() || !can_catch_bandage_infection())
		return
	if(!resists_bandage_infection())
		add_wound(/datum/wound/infection, silent = TRUE)

/obj/item/bodypart/proc/process_bloody_bandage()
	var/obj/item/natural/cloth/cloth = bandage
	if(!istype(cloth) || !owner || owner.stat == DEAD)
		return
	if(cloth.rancid_infection_due)
		if(world.time < cloth.rancid_infection_due)
			return
		cloth.rancid_infection_due = 0
		if(can_catch_bandage_infection())
			add_wound(/datum/wound/infection, silent = TRUE)
		return
	if(cloth.rancid)
		return
	if(!has_open_bleed())
		cloth.last_soak_tick = 0
		return
	if(cloth.last_soak_tick)
		cloth.rancid_progress += min(world.time - cloth.last_soak_tick, BANDAGE_SOAK_TICK_CAP)
	cloth.last_soak_tick = world.time
	if(cloth.rancid_progress < BANDAGE_RANCID_TIME)
		return
	cloth.turn_rancid()
	to_chat(owner, span_warning("The bandage on my [name] has gone rancid."))
	if(can_catch_bandage_infection() && !resists_bandage_infection())
		cloth.rancid_infection_due = world.time + rand(1, 6) MINUTES
