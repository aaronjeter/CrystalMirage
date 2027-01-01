; The ladder of trial ranks, lowest first (roguelike-progression.md): a line each.
;	trial_rank ID, POINTS, "name", "what it gives", "(its second row)"[, LATER]
; - ID makes RANK_<ID>, which game/data/run/rank_locks.asm uses for what the rank opens: a
;   line can be moved, and what it opens goes with it.
; - POINTS: what the rank costs after the one before it.
; - the name has up to 13 characters, the rows up to 18.
; - LATER: what it gives isn't in the game yet: the shrine and Celebi say so, not the rows.
; The number of ranks and the points of the last one follow from the list (at most 255
; points and NUM_BOONS ranks, the shrine's list).

DEF LATER EQU 1

MACRO trial_rank
	DEF RANK_\1 EQU const_value
	DEF _trial_points += \2
	DEF TRIAL_RANK_{d:const_value}_POINTS EQU _trial_points
	DEF TRIAL_RANK_{d:const_value}_NAME EQUS \3
	DEF TRIAL_RANK_{d:const_value}_ROW_1 EQUS \4
	DEF TRIAL_RANK_{d:const_value}_ROW_2 EQUS \5
	if _NARG == 6
		DEF TRIAL_RANK_{d:const_value}_LATER EQU \6
	else
		DEF TRIAL_RANK_{d:const_value}_LATER EQU 0
	endc
	DEF const_value += 1
ENDM

	const_def 1
	DEF _trial_points = 0
	trial_rank START_BOON,    1, "Starting boon", "A boon to start a", "run with."
	trial_rank SKY_CHARMS,    3, "Sky charms", "Charms that bring", "the weather."
	trial_rank MEW,           3, "Mew arrives", "Mew comes to live", "on the shore.", LATER
	trial_rank START_ITEM,    3, "Starting item", "An item to start a", "run with."
	trial_rank GAMBLE,        3, "The gamble", "A gambler may turn", "up on the way."
	trial_rank HAGGLER,       4, "Haggler", "A new boon to", "start with."
	trial_rank TIDE_POOL,     4, "The tide pool", "A pool opens on", "the shore.", LATER
	trial_rank PACTS_1,       4, "Three pacts", "Celebi knows three", "more pacts."
	trial_rank HERBS,         4, "Orbs, herbs", "Orbs and herbs", "among the items."
	trial_rank SHRINE,        4, "The shrine", "The shrine is", "built up.", LATER
	trial_rank START_TOKEN,   6, "Reroll Token", "A Reroll Token to", "start with."
	trial_rank FIELD_CHARMS,  6, "Field charms", "Charms that bring", "a terrain."
	trial_rank ABILITIES_1,   6, "Odd abilities", "Five more extra", "abilities."
	trial_rank GROVE,         6, "The grove", "A grove opens by", "the shore.", LATER
	trial_rank TITLE_1,       6, "First title", "A title for your", "run record.", LATER
	trial_rank CACHE,         7, "Mew's cache", "Mew hides a cache", "on the map."
	trial_rank CLAIRVOYANCE,  7, "Clairvoyance", "A new boon to", "start with."
	trial_rank PACTS_2,       7, "Wild pacts", "Celebi knows three", "wilder pacts."
	trial_rank TENT,          7, "The tent", "The tent goes up", "on the shore.", LATER
	trial_rank CHARM_CHOICE,  7, "Charm choice", "Five charms to", "start from."
	trial_rank ABILITIES_2,   9, "Trap skills", "Five more extra", "abilities."
	trial_rank INLAND,        9, "Inland path", "A path opens to", "the island's heart", LATER
	trial_rank GADGETS,       9, "Gadgets", "Odd gadgets among", "the items."
	trial_rank BOON_CHOICE,   9, "Boon choice", "Three boons to", "start from."
	trial_rank TITLE_2,       9, "Second title", "A new title for", "your run record.", LATER
	trial_rank TRICK_CHARMS, 11, "Trick charms", "Charms that bother", "foes or aid pals."
	trial_rank PEDIGREE,     11, "Pedigree", "A new boon to", "start with."
	trial_rank PLAZA,        11, "Statue plaza", "Statues of bosses", "you have beaten.", LATER
	trial_rank LEGENDS,      11, "Legends", "Legendary #mon", "on the wild nodes."
	trial_rank BLOOM,        12, "Full bloom", "Every season comes", "to the shore.", LATER
DEF NUM_TRIAL_RANKS EQU const_value - 1
DEF MAX_TRIAL_POINTS EQU _trial_points
	assert MAX_TRIAL_POINTS <= 255 && NUM_TRIAL_RANKS <= 32
