; Overworld weather per map (see engine/overworld/weather.asm).
; Indoor maps should not be listed; caves only get mist.
;  ow_weather      MAP, OW_WEATHER_*   - always this weather
;  ow_weather_zone MAP, WEATHER_ZONE_* - random weather shared by the whole zone

MACRO ow_weather
	map_id \1
	db \2 ; OW_WEATHER_* constant
ENDM

MACRO ow_weather_zone
	map_id \1
	db \2 | (1 << OW_WEATHER_ZONE_F)
ENDM

MACRO ow_weather_smog_city
; a zone map that can also have smog in the daytime when the zone is dry
	map_id \1
	db \2 | (1 << OW_WEATHER_ZONE_F) | (1 << OW_WEATHER_SMOG_CITY_F)
ENDM

MACRO weather_zone
; weather, chance (rolled every in-game hour)
; [second weather, chance, times of day (MORN | DAY | EVE | NITE)]
	db \1, \2
	if _NARG > 2
		assert (\2) + (\4) <= 255, "weather_zone chances add up to more than 100%"
		db \3, \4, \5
	else
		db OW_WEATHER_NONE, 0, 0
	endc
ENDM

OverworldWeatherZones:
	table_width 5
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_JOHTO_SOUTH
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_JOHTO_NORTH
	weather_zone OW_WEATHER_RAIN,       50 percent ; WEATHER_ZONE_LAKE_OF_RAGE_AREA
	weather_zone OW_WEATHER_SNOW,       50 percent ; WEATHER_ZONE_JOHTO_MOUNTAINS
	weather_zone OW_WEATHER_RAIN,       25 percent, OW_WEATHER_FOG, FOG_CHANCE, MORN ; WEATHER_ZONE_JOHTO_COAST
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_JOHTO_EAST_SEA
	weather_zone OW_WEATHER_RAIN,       15 percent ; WEATHER_ZONE_KANTO_WEST
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_KANTO_NORTH
	weather_zone OW_WEATHER_RAIN,       15 percent ; WEATHER_ZONE_KANTO_CENTRAL
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_KANTO_SOUTH
	weather_zone OW_WEATHER_RAIN,       50 percent, OW_WEATHER_FOG, FOG_CHANCE, MORN ; WEATHER_ZONE_KANTO_SEA
	weather_zone OW_WEATHER_SNOW,       50 percent ; WEATHER_ZONE_MT_SILVER
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_HOENN_SOUTHWEST
	weather_zone OW_WEATHER_RAIN,       25 percent, OW_WEATHER_FOG, FOG_CHANCE, MORN ; WEATHER_ZONE_HOENN_SEA
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_HOENN_CENTRAL
	weather_zone OW_WEATHER_SANDSTORM,  25 percent ; WEATHER_ZONE_HOENN_NORTH
	weather_zone OW_WEATHER_RAIN,       25 percent ; WEATHER_ZONE_HOENN_EAST
	weather_zone OW_WEATHER_RAIN,       25 percent, OW_WEATHER_FOG, FOG_CHANCE, MORN ; WEATHER_ZONE_HOENN_ISLANDS
	weather_zone OW_WEATHER_SNOW,       50 percent ; WEATHER_ZONE_HOENN_MOUNTAINS
	weather_zone OW_WEATHER_RAIN,       50 percent, OW_WEATHER_FOG, FOG_CHANCE, MORN ; WEATHER_ZONE_LAKE_OF_RAGE
	assert_table_length NUM_WEATHER_ZONES

OverworldWeatherMaps:
	db -1 ; end

WeatherHashTable:
; A shuffled list of 0-255 (Pearson hashing) used to roll zone weather.
	db $2f, $fa, $11, $8f, $67, $cd, $3e, $d6, $02, $b9, $d9, $0b, $83, $28, $f8, $7a
	db $8d, $14, $c3, $6f, $e6, $64, $92, $9d, $b6, $54, $fd, $27, $26, $2c, $73, $af
	db $85, $fc, $05, $3d, $6e, $c1, $46, $3f, $c7, $bb, $5d, $39, $72, $45, $f1, $53
	db $ef, $2b, $bf, $db, $7e, $7c, $18, $f7, $df, $97, $10, $4c, $f3, $37, $78, $91
	db $cc, $57, $69, $c5, $4e, $bc, $5e, $b7, $6b, $24, $96, $71, $a2, $9e, $3a, $33
	db $84, $b3, $b0, $de, $d4, $07, $5b, $e8, $dc, $ac, $48, $4f, $eb, $b2, $9c, $12
	db $c2, $ab, $a7, $1f, $7f, $a5, $6c, $88, $c6, $87, $4d, $34, $15, $86, $03, $a6
	db $60, $41, $e9, $2e, $9a, $35, $d7, $94, $29, $40, $51, $98, $95, $d1, $62, $ad
	db $a9, $e1, $25, $cb, $d8, $42, $c4, $e5, $cf, $44, $e3, $1b, $93, $7d, $17, $e0
	db $55, $22, $d5, $c9, $6d, $aa, $fb, $6a, $66, $4b, $da, $e7, $77, $3b, $59, $a4
	db $68, $0f, $f9, $70, $58, $f2, $76, $08, $5f, $ae, $ed, $b5, $c8, $23, $e4, $63
	db $8c, $89, $38, $21, $65, $ee, $61, $81, $31, $75, $f4, $0d, $a0, $52, $ca, $49
	db $a3, $1d, $ff, $06, $82, $09, $04, $0a, $16, $ba, $ce, $0e, $f0, $36, $0c, $a8
	db $8b, $bd, $43, $56, $f5, $00, $3c, $7b, $99, $5c, $32, $b1, $50, $1c, $2d, $2a
	db $8a, $1e, $b8, $30, $a1, $01, $e2, $79, $ea, $ec, $1a, $c0, $d2, $8e, $80, $20
	db $f6, $dd, $47, $19, $be, $90, $fe, $b4, $9f, $9b, $4a, $13, $5a, $d3, $d0, $74
