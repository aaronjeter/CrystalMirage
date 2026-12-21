MACRO wild_quality
; map, WILDQUALITY_* tier
	db GROUP_\1, MAP_\1, \2
ENDM

WildQualityMaps:
; Maps with their own wild build quality tier.
; Without an entry: WILDQUALITY_SEASONED in caves and forests (environment CAVE),
; else WILDQUALITY_NONE.
	db -1 ; end
