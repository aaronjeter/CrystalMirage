; Crystal Mirage's boons and pacts: names (up to 12 letters), descriptions (two lines of
; 18; a pact's is its blessing, with its curse in RunPactCurses), the item whose picture a
; boon has on the pick screen, and which of them are offered yet.

RunBoonNames:
	table_width 2
	dw .Spoils
	dw .ColdFeet
	dw .Tailwind
	dw .HomeTurf
	dw .Caltrops
	dw .LuckyStar
	dw .Veteran
	dw .Scavenger
	dw .Weatherproof
	dw .Insight
	dw .LastStand
	dw .Avarice
	dw .EliteFew
	dw .GlassCannon
	dw .Hubris
	dw .MirrorWorld
	dw .Undying
	dw .StormFront
	dw .Fortress
	dw .Blitz
	dw .Doppelganger
	dw .Swarm
	dw .Hourglass
	dw .Clairvoyance
	dw .FieldMedic
	dw .TwinStart
	dw .SecondNet
	dw .Haggler
	dw .Pedigree
	assert_table_length NUM_RUN_BOONS
.Spoils:       db "Spoils@"
.ColdFeet:     db "Cold Feet@"
.Tailwind:     db "Tailwind@"
.HomeTurf:     db "Home Turf@"
.Caltrops:     db "Caltrops@"
.LuckyStar:    db "Lucky Star@"
.Veteran:      db "Veteran@"
.Scavenger:    db "Scavenger@"
.Weatherproof: db "Weatherproof@"
.Insight:      db "Insight@"
.LastStand:    db "Last Stand@"
.Avarice: db "Avarice@"
.EliteFew: db "Elite Few@"
.GlassCannon: db "Glass Cannon@"
.Hubris: db "Hubris@"
.MirrorWorld: db "Mirror World@"
.Undying: db "Undying@"
.StormFront: db "Storm Front@"
.Fortress: db "Fortress@"
.Blitz: db "Blitz@"
.Doppelganger: db "Doppelganger@"
.Swarm: db "Swarm@"
.Hourglass: db "Hourglass@"
.Clairvoyance: db "Clairvoyance@"
.FieldMedic:   db "Field Medic@"
.TwinStart:    db "Twin Start@"
.SecondNet:    db "Second Net@"
.Haggler:      db "Haggler@"
.Pedigree:     db "Pedigree@"

RunBoonDescriptions:
	table_width 2
	dw .Spoils
	dw .ColdFeet
	dw .Tailwind
	dw .HomeTurf
	dw .Caltrops
	dw .LuckyStar
	dw .Veteran
	dw .Scavenger
	dw .Weatherproof
	dw .Insight
	dw .LastStand
	dw .Avarice
	dw .EliteFew
	dw .GlassCannon
	dw .Hubris
	dw .MirrorWorld
	dw .Undying
	dw .StormFront
	dw .Fortress
	dw .Blitz
	dw .Doppelganger
	dw .Swarm
	dw .Hourglass
	dw .Clairvoyance
	dw .FieldMedic
	dw .TwinStart
	dw .SecondNet
	dw .Haggler
	dw .Pedigree
	assert_table_length NUM_RUN_BOONS
.Spoils:
	db   "One more choice in"
	next "every boss reward.@"
.ColdFeet:
	db   "Bosses: one #mon"
	next "or one bar fewer.@"
.Tailwind:
	db   "A tailwind for two"
	next "turns each battle.@"
.HomeTurf:
	db   "Your terrain at"
	next "every battle start@"
.Caltrops:
	db   "Spikes on trainers"
	next "and boss #mon.@"
.LuckyStar:
	db   "Foes never land"
	next "critical hits.@"
.Veteran:
	db   "Your party is two"
	next "levels higher.@"
.Scavenger:
	db   "Choose the theme"
	next "of trainer picks.@"
.Weatherproof:
	db   "No damage from"
	next "weather or hazards@"
.Insight:
	db   "The map shows a"
	next "boss's whole team.@"
.LastStand:
	db   "At a boss, your"
	next "first KO survives.@"

; (a pact: its blessing)
.Avarice:
	db   "Five items a pick;"
	next "two spoils picks.@"
.EliteFew:
	db   "Your party is six"
	next "levels higher.@"
.GlassCannon:
	db   "Your #mon deal"
	next "1.5 times damage.@"
.Hubris:
	db   "Two spoils picks"
	next "from every boss.@"
.MirrorWorld:
	db   "An ability and a"
	next "charm pick now.@"
.Undying:
	db   "The fallen return"
	next "after each boss.@"
.StormFront:
	db   "A tailwind as each"
	next "battle starts.@"
.Fortress:
	db   "All charm and"
	next "ability slots open@"
.Blitz:
	db   "Your moves go"
	next "first more often.@"
.Doppelganger:
	db   "A copy of one of"
	next "your #mon.@"
.Swarm:
	db   "Catch every wild"
	next "#mon at a stop@"
.Hourglass:
	db   "A lost battle can"
	next "start over.@"

; (the starting boons)
.Clairvoyance:
	db   "The map names what"
	next "waits at each ?.@"
.FieldMedic:
	db   "Your party heals a"
	next "little after wins.@"
.TwinStart:
	db   "Take a second of"
	next "the three offered.@"
.SecondNet:
	db   "Two catches at"
	next "each wild stop.@"
.Haggler:
	db   "A Reroll Token at"
	next "every stage.@"
.Pedigree:
	db   "Wild #mon are"
	next "better built.@"

RunPactCurses:
	table_width 2
	dw .Avarice
	dw .EliteFew
	dw .GlassCannon
	dw .Hubris
	dw .MirrorWorld
	dw .Undying
	dw .StormFront
	dw .Fortress
	dw .Blitz
	dw .Doppelganger
	dw .Swarm
	dw .Hourglass
	assert_table_length NUM_PACTS
.Avarice:
	db   "Centers no longer"
	next "heal your party.@"
.EliteFew:
	db   "Your party holds"
	next "only three.@"
.GlassCannon:
	db   "They also take"
	next "1.5 times damage.@"
.Hubris:
	db   "Bosses get one"
	next "more trick.@"
.MirrorWorld:
	db   "Type matchups are"
	next "turned around.@"
.Undying:
	db   "No more Revives or"
	next "Recovery picks.@"
.StormFront:
	db   "Trick Room in all"
	next "boss battles.@"
.Fortress:
	db   "Rocks and Spikes"
	next "on your side.@"
.Blitz:
	db   "Your #mon's HP"
	next "is halved.@"
.Doppelganger:
	db   "Bosses copy one of"
	next "your #mon too.@"
.Swarm:
	db   "Trainers bring one"
	next "#mon more.@"
.Hourglass:
	db   "Boss wins no"
	next "longer heal.@"

RunBoonPictures:
	table_width 2
	dw NUGGET        ; RUNBOON_SPOILS
	dw SMOKE_BALL    ; RUNBOON_COLD_FEET
	dw SHARP_BEAK    ; RUNBOON_TAILWIND
	dw MIRACLE_SEED  ; RUNBOON_HOME_TURF
	dw POISON_BARB   ; RUNBOON_CALTROPS
	dw STAR_PIECE    ; RUNBOON_LUCKY_STAR
	dw FOCUS_BAND    ; RUNBOON_VETERAN
	dw ITEMFINDER    ; RUNBOON_SCAVENGER
	dw LEFTOVERS     ; RUNBOON_WEATHERPROOF
	dw SCOPE_LENS    ; RUNBOON_INSIGHT
	dw KINGS_ROCK    ; RUNBOON_LAST_STAND
	assert_table_length NUM_SPOILS_BOONS

RunStartBoonPictures:
	table_width 2
	dw TWISTEDSPOON  ; RUNBOON_CLAIRVOYANCE
	dw POTION        ; RUNBOON_FIELD_MEDIC
	dw POKE_BALL     ; RUNBOON_TWIN_START
	dw GREAT_BALL    ; RUNBOON_SECOND_NET
	dw AMULET_COIN   ; RUNBOON_HAGGLER
	dw RARE_CANDY    ; RUNBOON_PEDIGREE
	assert_table_length NUM_START_BOONS

RunStartBoons:
; per starting boon: the milestone that unlocks it, and TRUE if it can be offered
	table_width 2
	db MILESTONE_STAGE_5,     FALSE ; RUNBOON_CLAIRVOYANCE (until the user has seen its node map texts)
	db MILESTONE_STAGE_5,     TRUE  ; RUNBOON_FIELD_MEDIC
	db MILESTONE_CHAMPION,    TRUE  ; RUNBOON_TWIN_START
	db MILESTONE_CHAMPION,    TRUE  ; RUNBOON_SECOND_NET
	db MILESTONE_CLASSIC_WIN, TRUE  ; RUNBOON_HAGGLER
	db MILESTONE_ENDLESS_1,   TRUE  ; RUNBOON_PEDIGREE
	assert_table_length NUM_START_BOONS

RunBoonsOffered:
; TRUE: the boon can be a boss's spoils (its effect is built)
	table_width 1
	db TRUE  ; RUNBOON_SPOILS
	db TRUE  ; RUNBOON_COLD_FEET
	db TRUE  ; RUNBOON_TAILWIND
	db TRUE  ; RUNBOON_HOME_TURF
	db TRUE  ; RUNBOON_CALTROPS
	db TRUE  ; RUNBOON_LUCKY_STAR
	db TRUE  ; RUNBOON_VETERAN
	db TRUE  ; RUNBOON_SCAVENGER
	db TRUE  ; RUNBOON_WEATHERPROOF
	db FALSE ; RUNBOON_INSIGHT
	db TRUE  ; RUNBOON_LAST_STAND
	assert_table_length NUM_SPOILS_BOONS

RunPactsOffered:
; TRUE: the pact can be offered at the pact stop (it is built)
	table_width 1
	db TRUE  ; RUNPACT_AVARICE
	db FALSE ; RUNPACT_ELITE_FEW
	db TRUE  ; RUNPACT_GLASS_CANNON
	db TRUE  ; RUNPACT_HUBRIS
	db TRUE  ; RUNPACT_MIRROR_WORLD
	db TRUE  ; RUNPACT_UNDYING
	db TRUE  ; RUNPACT_STORM_FRONT
	db TRUE  ; RUNPACT_FORTRESS
	db TRUE  ; RUNPACT_BLITZ
	db TRUE  ; RUNPACT_DOPPELGANGER
	db FALSE ; RUNPACT_SWARM
	db FALSE ; RUNPACT_HOURGLASS
	assert_table_length NUM_PACTS
