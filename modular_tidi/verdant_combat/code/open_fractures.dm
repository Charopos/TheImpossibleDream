/datum/wound/fracture
	bleed_rate = 0

/datum/wound/fracture/head/brain
	bleed_rate = 0

/datum/wound/fracture/mouth
	bleed_rate = 0

/datum/wound/fracture/chest
	bleed_rate = 0

/datum/wound/fracture/groin
	bleed_rate = 0

/datum/wound/fracture/on_bodypart_gain(obj/item/bodypart/affected)
	. = ..()
	if(istype(src, /datum/wound/fracture/no_bleed) || !prob(OPEN_FRACTURE_CHANCE))
		return
	affected.add_wound(/datum/wound/puncture/open_fracture, crit_message = TRUE)

/datum/wound/puncture/open_fracture
	name = "open fracture"
	check_name = span_bone("<B>OPEN FRACTURE</B>")
	severity = WOUND_SEVERITY_SEVERE
	crit_message = list(
		"The bone breaks through the skin!",
		"Bone juts out of the %BODYPART!",
	)
	whp = 40
	sewn_whp = 20
	bleed_rate = OPEN_FRACTURE_BLEED_RATE
	sewn_bleed_rate = 0.1
	clotting_rate = 0.02
	sewn_clotting_rate = 0.02
	clotting_threshold = 0.5
	sewn_clotting_threshold = 0.25
	sew_threshold = 100
