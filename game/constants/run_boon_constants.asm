; Crystal Mirage's boons (roguelike-boons.md): run modifiers the player holds for the rest
; of the run. A bit each in wRunBoons (CheckRunBoon); the tables in game/data/run/boons.asm
; follow this order.
	const_def
; the spoils boons (one may be a boss's spoils)
	const RUNBOON_SPOILS       ; a boss's spoils offer one more choice
	const RUNBOON_COLD_FEET    ; every boss brings one Pokémon fewer (never fewer than COLD_FEET_MIN)
	const RUNBOON_TAILWIND     ; a tailwind behind the player's side as a battle starts
	const RUNBOON_HOME_TURF    ; a terrain the player chose as a battle starts
	const RUNBOON_CALTROPS     ; Spikes on the foe's side in trainer battles
	const RUNBOON_LUCKY_STAR   ; no critical hits against the player's side
	const RUNBOON_VETERAN      ; the party is BOON_VETERAN_LEVELS above the stage's level
	const RUNBOON_SCAVENGER    ; the player chooses the theme of a won trainer stop's pick
	const RUNBOON_WEATHERPROOF ; no weather or hazard damage for the player's side
	const RUNBOON_INSIGHT      ; the node map shows a boss's whole team
	const RUNBOON_LAST_STAND   ; in a boss battle, the player's first Pokémon to faint holds on at 1 HP
DEF NUM_SPOILS_BOONS EQU const_value
; Celebi's pacts: a blessing and a curse each (one a run, from the pact stop)
DEF FIRST_PACT EQU const_value
	const RUNPACT_AVARICE       ; picks offer PACT_AVARICE_OFFERS, bosses give two spoils picks / Centers don't heal
	const RUNPACT_ELITE_FEW     ; the party is PACT_ELITE_LEVELS higher / it holds PACT_ELITE_PARTY Pokémon
	const RUNPACT_GLASS_CANNON  ; all damage in the run's battles is x1.5, dealt and taken
	const RUNPACT_HUBRIS        ; bosses give two spoils picks / every boss has one more gimmick
	const RUNPACT_MIRROR_WORLD  ; an Ability pick and a Charm pick at once / type matchups are inverted
	const RUNPACT_UNDYING       ; the fallen return after every boss / no Revives or Recovery picks are offered
	const RUNPACT_STORM_FRONT   ; a tailwind as every battle starts / Trick Room in every boss battle
	const RUNPACT_FORTRESS      ; every extras slot is open / Stealth Rock and Spikes on the player's side in every battle
	const RUNPACT_BLITZ         ; the player's moves have +1 priority / the player's Pokémon have half their HP in battle
	const RUNPACT_DOPPELGANGER  ; a copy of a party Pokémon / every boss has the mirror gimmick
	const RUNPACT_SWARM         ; (not built)
	const RUNPACT_HOURGLASS     ; (not built)
DEF NUM_PACTS EQU const_value - FIRST_PACT
DEF NUM_RUN_BOONS EQU const_value

DEF RUN_BOON_BYTES EQU 8 ; wRunBoons
	assert NUM_RUN_BOONS <= RUN_BOON_BYTES * 8

DEF COLD_FEET_MIN EQU 3 ; the ace and two more
DEF BOON_TAILWIND_TURNS EQU 2
DEF BOON_VETERAN_LEVELS EQU 2
DEF BOON_HOME_TURF_TURNS EQU 3
DEF PACT_STORM_TURNS EQU 3
DEF PACT_ELITE_LEVELS EQU 6
DEF PACT_ELITE_PARTY EQU 3
DEF PACT_AVARICE_OFFERS EQU 5
DEF PACT_OFFERS EQU 3 ; the pact stop shows this many
DEF MIRAGE_PICK_BOON EQU $fb ; MirageSpoilsPick's wScriptVar: a boon was picked (wGivePick) and is held
