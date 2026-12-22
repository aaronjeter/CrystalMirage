CharmNames:
; entries correspond to CHARM_* constants
	table_width 2
	dw NoCharmNameString
if DEF(_CHARM_TEST)
rept FIRST_MIRAGE_CHARM - 1
	dw NoCharmNameString
endr
endc
	dw NormalPinNameString
	dw FightingPinNameString
	dw FlyingPinNameString
	dw PoisonPinNameString
	dw GroundPinNameString
	dw RockPinNameString
	dw BugPinNameString
	dw GhostPinNameString
	dw SteelPinNameString
	dw FirePinNameString
	dw WaterPinNameString
	dw GrassPinNameString
	dw ElectricPinNameString
	dw PsychicPinNameString
	dw IcePinNameString
	dw DragonPinNameString
	dw DarkPinNameString
	dw FairyPinNameString
	dw FistCharmNameString
	dw FangCharmNameString
	dw BladeCharmNameString
	dw EchoCharmNameString
	dw WildCharmNameString
	dw EdgeCharmNameString
	dw FocusCharmNameString
	dw HasteCharmNameString
	dw GuardCharmNameString
	dw FloatCharmNameString
	dw SoakCharmNameString
	dw VoltCharmNameString
	dw FlameCharmNameString
	dw SapCharmNameString
	dw RodCharmNameString
	dw DrainCharmNameString
	dw AwakeCharmNameString
	dw CalmCharmNameString
	dw RainCharmNameString
	dw SunCharmNameString
	dw SandCharmNameString
	dw SnowCharmNameString
	dw SparkCharmNameString
	dw MeadowCharmNameString
	dw MistyCharmNameString
	dw MindCharmNameString
	dw ScareCharmNameString
	dw DazeCharmNameString
	dw SnareCharmNameString
	dw PalCharmNameString
	dw LinkCharmNameString
	assert_table_length NUM_CHARMS + 1

; up to 12 characters

NoCharmNameString:
	db "No Charm@"

NormalPinNameString:
	db "Normal Pin@"

FightingPinNameString:
	db "Fighting Pin@"

FlyingPinNameString:
	db "Flying Pin@"

PoisonPinNameString:
	db "Poison Pin@"

GroundPinNameString:
	db "Ground Pin@"

RockPinNameString:
	db "Rock Pin@"

BugPinNameString:
	db "Bug Pin@"

GhostPinNameString:
	db "Ghost Pin@"

SteelPinNameString:
	db "Steel Pin@"

FirePinNameString:
	db "Fire Pin@"

WaterPinNameString:
	db "Water Pin@"

GrassPinNameString:
	db "Grass Pin@"

ElectricPinNameString:
	db "Electric Pin@"

PsychicPinNameString:
	db "Psychic Pin@"

IcePinNameString:
	db "Ice Pin@"

DragonPinNameString:
	db "Dragon Pin@"

DarkPinNameString:
	db "Dark Pin@"

FairyPinNameString:
	db "Fairy Pin@"

FistCharmNameString:
	db "Fist Charm@"

FangCharmNameString:
	db "Fang Charm@"

BladeCharmNameString:
	db "Blade Charm@"

EchoCharmNameString:
	db "Echo Charm@"

WildCharmNameString:
	db "Wild Charm@"

EdgeCharmNameString:
	db "Edge Charm@"

FocusCharmNameString:
	db "Focus Charm@"

HasteCharmNameString:
	db "Haste Charm@"

GuardCharmNameString:
	db "Guard Charm@"

FloatCharmNameString:
	db "Float Charm@"

SoakCharmNameString:
	db "Soak Charm@"

VoltCharmNameString:
	db "Volt Charm@"

FlameCharmNameString:
	db "Flame Charm@"

SapCharmNameString:
	db "Sap Charm@"

RodCharmNameString:
	db "Rod Charm@"

DrainCharmNameString:
	db "Drain Charm@"

AwakeCharmNameString:
	db "Awake Charm@"

CalmCharmNameString:
	db "Calm Charm@"

RainCharmNameString:
	db "Rain Charm@"

SunCharmNameString:
	db "Sun Charm@"

SandCharmNameString:
	db "Sand Charm@"

SnowCharmNameString:
	db "Snow Charm@"

SparkCharmNameString:
	db "Spark Charm@"

MeadowCharmNameString:
	db "Meadow Charm@"

MistyCharmNameString:
	db "Misty Charm@"

MindCharmNameString:
	db "Mind Charm@"

ScareCharmNameString:
	db "Scare Charm@"

DazeCharmNameString:
	db "Daze Charm@"

SnareCharmNameString:
	db "Snare Charm@"

PalCharmNameString:
	db "Pal Charm@"

LinkCharmNameString:
	db "Link Charm@"
