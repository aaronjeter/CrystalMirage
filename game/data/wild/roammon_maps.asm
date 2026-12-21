; Maps that roaming monsters can be on, and possible maps they can jump to.
; This game has no roaming monsters: NUM_ROAMMON_MAPS placeholder entries.
MACRO roam_map
	map_id \1
	db _NARG - 1
	rept _NARG - 1
		map_id \2
		shift
	endr
	db 0
	DEF list_index += 1
ENDM

RoamMaps:
	list_start
	; start map, ...other maps
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	roam_map STOP_PLACEHOLDER, STOP_PLACEHOLDER
	assert_list_length NUM_ROAMMON_MAPS
	db -1 ; end
