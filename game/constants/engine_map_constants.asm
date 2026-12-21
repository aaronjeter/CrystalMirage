; Maps, scenes, map scripts and spawn points that engine code refers to.
; Engine code uses only the names on the left; a game with other maps changes
; this file and nothing in the engine.
;
; engine_map NAME, MAP     GROUP_NAME and MAP_NAME are MAP's (usable with map_id,
;                          warp, setmapscene and cp GROUP_/MAP_NAME)
; no_engine_map NAME       GROUP_NAME and MAP_NAME match no map
; A scene name can be "0" and a script name any label (a do-nothing script) when its
; map is gone.

MACRO engine_map
	DEF GROUP_\1 EQU GROUP_\2
	DEF MAP_\1 EQU MAP_\2
ENDM

MACRO no_engine_map
	DEF GROUP_\1 EQU $ff
	DEF MAP_\1 EQU $ff
ENDM

; The Bug-Catching Contest's gates (same map group): contest music, no map name sign,
; the warp and scenes after the results.
	no_engine_map BUG_CONTEST_ENTRY_GATE
	no_engine_map BUG_CONTEST_RESULTS_GATE
DEF BUG_CONTEST_ENTRY_GATE_NOOP_SCENE   EQU 0
DEF BUG_CONTEST_RESULTS_GATE_NOOP_SCENE EQU 0

; Ports with no map name sign (same map group).
	no_engine_map NO_SIGN_PORT_1
	no_engine_map NO_SIGN_PORT_2

; Outdoor maps inside indoor maps (same map group): Dig and Escape Rope don't lead to them.
	no_engine_map INNER_OUTDOOR_MAP_1
	no_engine_map INNER_OUTDOOR_MAP_2

; Rain until the Red Gyarados is gone; Magikarp there are longer.
	no_engine_map RED_GYARADOS_LAKE

; Where the roaming Raikou and Entei start (must be real maps).
	no_engine_map RAIKOU_START_MAP
	no_engine_map ENTEI_START_MAP

; The map group whose roof colors are looked up per map (HoennRoofMaps).
	no_engine_map HOENN_ROOFS_MAP

; Key items and the Squirtbottle: the map where each works and the script it runs.
	no_engine_map BASEMENT_KEY_MAP
	no_engine_map CARD_KEY_MAP
	no_engine_map SQUIRTBOTTLE_MAP
DEF BASEMENT_KEY_SCRIPT EQUS "NoEngineMapScript"
DEF CARD_KEY_SCRIPT EQUS "NoEngineMapScript"
DEF SQUIRTBOTTLE_SCRIPT EQUS "NoEngineMapScript"

; The town whose scene is reset when the Rockets take the Radio Tower.
	no_engine_map RADIO_ROCKETS_TOWN
DEF RADIO_ROCKETS_TOWN_NOOP_SCENE EQU 0

; Mom's phone call: the map groups she names.
	no_engine_map MOM_TOWN_1
	no_engine_map MOM_TOWN_2
	no_engine_map MOM_TOWN_3
	no_engine_map MOM_TOWN_4
	no_engine_map MOM_TOWN_5

; Ruins of Alph chambers whose walls open: Flash (Aerodactyl), an Escape Rope (Kabuto).
	no_engine_map AERODACTYL_WALL_MAP
	no_engine_map KABUTO_WALL_MAP

; The title defense challengers' lines (NUM_TITLE_CHALLENGERS rows of 3 texts).
DEF TITLE_DEFENSE_TEXTS EQUS "NoTitleDefenseTexts"

; Where Continue puts the player after beating Red.
DEF SPAWN_AFTER_RED EQU SPAWN_HOME
