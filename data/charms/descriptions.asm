	compress_descriptions

CharmDescriptions:
; entries correspond to CHARM_* constants
	table_width 2
	dw NoCharmDesc
if DEF(_CHARM_TEST)
rept FIRST_MIRAGE_CHARM - 1
	dw NoCharmDesc
endr
endc
	dw NormalPinDesc
	dw FightingPinDesc
	dw FlyingPinDesc
	dw PoisonPinDesc
	dw GroundPinDesc
	dw RockPinDesc
	dw BugPinDesc
	dw GhostPinDesc
	dw SteelPinDesc
	dw FirePinDesc
	dw WaterPinDesc
	dw GrassPinDesc
	dw ElectricPinDesc
	dw PsychicPinDesc
	dw IcePinDesc
	dw DragonPinDesc
	dw DarkPinDesc
	dw FairyPinDesc
	dw FistCharmDesc
	dw FangCharmDesc
	dw BladeCharmDesc
	dw EchoCharmDesc
	dw WildCharmDesc
	dw EdgeCharmDesc
	dw FocusCharmDesc
	dw HasteCharmDesc
	dw GuardCharmDesc
	dw FloatCharmDesc
	dw SoakCharmDesc
	dw VoltCharmDesc
	dw FlameCharmDesc
	dw SapCharmDesc
	dw RodCharmDesc
	dw DrainCharmDesc
	dw AwakeCharmDesc
	dw CalmCharmDesc
	dw RainCharmDesc
	dw SunCharmDesc
	dw SandCharmDesc
	dw SnowCharmDesc
	dw SparkCharmDesc
	dw MeadowCharmDesc
	dw MistyCharmDesc
	dw MindCharmDesc
	dw ScareCharmDesc
	dw DazeCharmDesc
	dw SnareCharmDesc
	dw PalCharmDesc
	dw LinkCharmDesc
	assert_table_length NUM_CHARMS + 1

; two lines of up to 18 characters

NoCharmDesc:
	desc "No charm.@"

NormalPinDesc:
	desc "Same-type bonus"
	next "for Normal moves.@"

FightingPinDesc:
	desc "Same-type bonus"
	next "for Fighting moves@"

FlyingPinDesc:
	desc "Same-type bonus"
	next "for Flying moves.@"

PoisonPinDesc:
	desc "Same-type bonus"
	next "for Poison moves.@"

GroundPinDesc:
	desc "Same-type bonus"
	next "for Ground moves.@"

RockPinDesc:
	desc "Same-type bonus"
	next "for Rock moves.@"

BugPinDesc:
	desc "Same-type bonus"
	next "for Bug moves.@"

GhostPinDesc:
	desc "Same-type bonus"
	next "for Ghost moves.@"

SteelPinDesc:
	desc "Same-type bonus"
	next "for Steel moves.@"

FirePinDesc:
	desc "Same-type bonus"
	next "for Fire moves.@"

WaterPinDesc:
	desc "Same-type bonus"
	next "for Water moves.@"

GrassPinDesc:
	desc "Same-type bonus"
	next "for Grass moves.@"

ElectricPinDesc:
	desc "Same-type bonus"
	next "for Electric moves@"

PsychicPinDesc:
	desc "Same-type bonus"
	next "for Psychic moves.@"

IcePinDesc:
	desc "Same-type bonus"
	next "for Ice moves.@"

DragonPinDesc:
	desc "Same-type bonus"
	next "for Dragon moves.@"

DarkPinDesc:
	desc "Same-type bonus"
	next "for Dark moves.@"

FairyPinDesc:
	desc "Same-type bonus"
	next "for Fairy moves.@"

FistCharmDesc:
	desc "Same-type bonus"
	next "for punches.@"

FangCharmDesc:
	desc "Same-type bonus"
	next "for biting moves.@"

BladeCharmDesc:
	desc "Same-type bonus"
	next "for slicing moves.@"

EchoCharmDesc:
	desc "Same-type bonus"
	next "for sound moves.@"

WildCharmDesc:
	desc "Super-effective"
	next "hits do 1.1x.@"

EdgeCharmDesc:
	desc "Physical moves do"
	next "1.15x damage.@"

FocusCharmDesc:
	desc "Special moves do"
	next "1.15x damage.@"

HasteCharmDesc:
	desc "Raises Speed to"
	next "1.15x.@"

GuardCharmDesc:
	desc "Takes a tenth less"
	next "from moves.@"

FloatCharmDesc:
	desc "Grants the ability"
	next "Levitate.@"

SoakCharmDesc:
	desc "Grants the ability"
	next "Water Absorb.@"

VoltCharmDesc:
	desc "Grants the ability"
	next "Volt Absorb.@"

FlameCharmDesc:
	desc "Grants the ability"
	next "Flash Fire.@"

SapCharmDesc:
	desc "Grants the ability"
	next "Sap Sipper.@"

RodCharmDesc:
	desc "Grants the ability"
	next "Lightning Rod.@"

DrainCharmDesc:
	desc "Grants the ability"
	next "Storm Drain.@"

AwakeCharmDesc:
	desc "Grants the ability"
	next "Insomnia.@"

CalmCharmDesc:
	desc "Grants the ability"
	next "Own Tempo.@"

RainCharmDesc:
	desc "Grants the ability"
	next "Drizzle.@"

SunCharmDesc:
	desc "Grants the ability"
	next "Drought.@"

SandCharmDesc:
	desc "Grants the ability"
	next "Sand Stream.@"

SnowCharmDesc:
	desc "Grants the ability"
	next "Snow Warning.@"

SparkCharmDesc:
	desc "Grants the ability"
	next "Electric Surge.@"

MeadowCharmDesc:
	desc "Grants the ability"
	next "Grassy Surge.@"

MistyCharmDesc:
	desc "Grants the ability"
	next "Misty Surge.@"

MindCharmDesc:
	desc "Grants the ability"
	next "Psychic Surge.@"

ScareCharmDesc:
	desc "Grants the ability"
	next "Intimidate.@"

DazeCharmDesc:
	desc "Grants the ability"
	next "Mystify.@"

SnareCharmDesc:
	desc "Grants the ability"
	next "Snare.@"

PalCharmDesc:
	desc "Grants the ability"
	next "Friend Guard.@"

LinkCharmDesc:
	desc "Grants the ability"
	next "Telepathy.@"

	end_compress_descriptions
