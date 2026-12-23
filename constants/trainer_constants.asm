DEF __trainer_class__ = 0

MACRO trainerclass
	DEF \1 EQU __trainer_class__
	DEF __trainer_class__ += 1
	const_def 1
ENDM

; trainer class ids
; `trainerclass` indexes are for:
; - TrainerClassNames (see data/trainers/class_names.asm)
; - TrainerClassAttributes (see data/trainers/attributes.asm)
; - TrainerClassDVs (see data/trainers/dvs.asm)
; - TrainerGroups (see data/trainers/party_pointers.asm)
; - TrainerEncounterMusic (see data/trainers/encounter_music.asm)
; - TrainerPicPointers (see data/trainers/pic_pointers.asm)
; - TrainerPalettes (see data/trainers/palettes.asm)
; - BTTrainerClassSprites (see data/trainers/sprites.asm)
; - BTTrainerClassGenders (see data/trainers/genders.asm)
; trainer constants are Trainers indexes, for the sub-tables of TrainerGroups (see data/trainers/parties.asm)
DEF CHRIS EQU __trainer_class__
	trainerclass TRAINER_NONE ; 0
	const PHONECONTACT_MOM
	const PHONECONTACT_BIKESHOP
	const PHONECONTACT_BILL
	const PHONECONTACT_ELM
	const PHONECONTACT_BUENA
	const PHONECONTACT_OAK
	const PHONECONTACT_BIRCH
DEF NUM_NONTRAINER_PHONECONTACTS EQU const_value - 1

	trainerclass FALKNER ; 1
	const FALKNER1
	const FALKNER2
	const FALKNER3
	const WCFALKNER
	const RUN_FALKNER ; a Crystal Mirage boss

	trainerclass WHITNEY ; 2
	const WHITNEY1
	const WHITNEY2
	const WHITNEY3
	const RUN_WHITNEY ; a Crystal Mirage boss

	trainerclass BUGSY ; 3
	const BUGSY1
	const BUGSY2
	const BUGSY3
	const RUN_BUGSY ; a Crystal Mirage boss

	trainerclass MORTY ; 4
	const MORTY1
	const MORTY2
	const MORTY3
	const RUN_MORTY ; a Crystal Mirage boss
	const RUN_MORTY_MEGA ; the same with its Mega

	trainerclass PRYCE ; 5
	const PRYCE1
	const PRYCE2
	const PRYCE3
	const RUN_PRYCE ; a Crystal Mirage boss
	const RUN_PRYCE_MEGA ; the same with its Mega

	trainerclass JASMINE ; 6
	const JASMINE1
	const JASMINE2
	const JASMINE3
	const RUN_JASMINE ; a Crystal Mirage boss
	const RUN_JASMINE_MEGA ; the same with its Mega

	trainerclass CHUCK ; 7
	const CHUCK1
	const CHUCK2
	const CHUCK3
	const RUN_CHUCK ; a Crystal Mirage boss
	const RUN_CHUCK_MEGA ; the same with its Mega

	trainerclass CLAIR ; 8
	const CLAIR1
	const CLAIR2
	const CLAIR3
	const RUN_CLAIR ; a Crystal Mirage boss
	const RUN_CLAIR_MEGA ; the same with its Mega

	trainerclass RIVAL1 ; 9
	const RIVAL1_1
	const RIVAL1_2
	const RIVAL1_3
	const RIVAL1_4
	const RIVAL1_5

	trainerclass OAK ; a
	const WC_OAK

	trainerclass WILL ; b
	const WILL1
	const WILL2
	const RUN_WILL ; a Crystal Mirage boss
	const RUN_WILL_MEGA ; the same with its Mega

	trainerclass CAL ; c
	const CAL1_UNUSED

	trainerclass BRUNO ; d
	const BRUNO1
	const BRUNO2
	const RUN_BRUNO ; a Crystal Mirage boss
	const RUN_BRUNO_MEGA ; the same with its Mega

	trainerclass KAREN ; e
	const KAREN1
	const KAREN2
	const RUN_KAREN ; a Crystal Mirage boss
	const RUN_KAREN_MEGA ; the same with its Mega

	trainerclass KOGA ; f
	const KOGA1
	const KOGA2
	const RUN_KOGA ; a Crystal Mirage boss

	trainerclass CHAMPION ; 10
	const LANCE
	const LANCE2
	const LANCE3
	const CHAMP_CHAMPION ; a Crystal Mirage Champion
	const RUN_LANCE ; a Crystal Mirage boss
	const RUN_LANCE_MEGA ; the same with its Mega

	trainerclass BROCK ; 11
	const BROCK1
	const BROCK2
	const BROCK3
	const RUN_BROCK ; a Crystal Mirage boss
	const RUN_BROCK_MEGA ; the same with its Mega

	trainerclass MISTY ; 12
	const MISTY1
	const MISTY2
	const MISTY3
	const RUN_MISTY ; a Crystal Mirage boss
	const RUN_MISTY_MEGA ; the same with its Mega

	trainerclass LT_SURGE ; 13
	const LT_SURGE1
	const LT_SURGE2
	const LT_SURGE3
	const RUN_LT_SURGE ; a Crystal Mirage boss

	trainerclass SCIENTIST ; 14
	const ROSS
	const MITCH
	const JED
	const MARC
	const RICH
	const MAUVILLE_ADAM
	const MAUVILLE_JAMES
	const MAUVILLE_JEFFREY
	const MAUVILLE_BRUCE
	const STOP_SCIENTIST_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SCIENTIST_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SCIENTIST_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass ERIKA ; 15
	const ERIKA1
	const ERIKA2
	const ERIKA3
	const RUN_ERIKA ; a Crystal Mirage boss

	trainerclass YOUNGSTER ; 16
	const JOEY
	const MIKEY
	const ALBERT
	const GORDON
	const SAMUEL
	const IAN
	const WARREN
	const JIMMY
	const OWEN
	const JASON
	const RONALD1
	const RONALD2
	const RONALD3
	const RUSTBORO_JOSH
	const RUSTBORO_TOMMY
	const ROUTE102_CALVIN
	const ROUTE104_BILLY	
	const ROUTE116_JOHNSON
	const ROUTE110_TIMMY
	const ROUTE113_LAO
	const ROUTE113_DILLON
	const FACILITY_KANTO_1 ; challenge facility intro
	const RONALD_TD

	trainerclass SCHOOLBOY ; 17
	const JACK
	const KIPP
	const ALAN1
	const DANNY
	const TOMMY
	const DUDLEY
	const NATE
	const RICKY
	const FACILITY_JOHTO_1 ; challenge facility intro
	const FACILITY_HOENN_1 ; challenge facility intro

	trainerclass BIRD_KEEPER ; 18
	const ROD
	const ABE
	const BRYAN
	const TOBY
	const VANCE
	const HANK
	const ROY
	const JOSE
	const PETER
	const ROUTE105_JOSUE
	const FORTREE_HUMBERT
	const FORTREE_DARIUS
	const ROUTE118_CHESTER
	const ROUTE118_PERRY
	const ROUTE113_COBY
	const ROUTE119_PHIL
	const ROUTE119_HUGH
	const ROUTE120_ROBERT
	const ROUTE120_COLIN
	const STOP_BIRD_KEEPER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BIRD_KEEPER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BIRD_KEEPER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass LASS ; 19
	const CARRIE
	const BRIDGET
	const ALICE
	const KRISE
	const CONNIE
	const LINDA
	const SHANNON
	const MICHELLE
	const ELLEN
	const ROUTE104_HALEY
	const ROUTE116_KAREN
	const MOON_MIRIAM
	const ROUTE118_ANNIE
	const SOOTOPOLIS_ANDREA
	const SOOTOPOLIS_CRISSY
	const FACILITY_KANTO_2 ; challenge facility intro
	const FACILITY_JOHTO_2 ; challenge facility intro
	const TESTROOM_TRIPLES ; the Test Room's triple battle
	const STOP_LASS_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_LASS_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_LASS_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass JANINE ; 1a
	const JANINE1
	const JANINE2
	const JANINE3
	const RUN_JANINE ; a Crystal Mirage boss

	trainerclass COOLTRAINERM ; 1b
	const NICK
	const PAUL
	const CODY
	const GAVEN
	const RYAN
	const BLAKE
	const SEAN
	const KEVIN
	const DARIN
	const PETALBURG_PARKER
	const PETALBURG_GEORGE
	const LAVARIDGE_GERALD
	const DALORIC1
	const DALORIC2
	const CONTEST_CRYSTAL1
	const CONTEST_CRYSTAL2
	const ASHEN_GAUNTLET1
	const WEEKDAY_WESLEY
	const WEEKDAY_ARTHUR
	const WEEKDAY_SANTOS
	const EVERGRANDE_DUNGEON_M1
	const EVERGRANDE_DUNGEON_M2
	const EVERGRANDE_DUNGEON_M3
	const EVERGRANDE_DUNGEON_M4
	const EVERGRANDE_DUNGEON_M5
	const EVERGRANDE_DUNGEON_M6
	const EVERGRANDE_DUNGEON_M7
	const EVERGRANDE_DUNGEON_M8
	const EVERGRANDE_DUNGEON_M9
	const FACILITY_JOHTO_6 ; challenge facility (intermediate)
	const FACILITY_HOENN_6 ; challenge facility (intermediate)
	const FACILITY_KANTO_9 ; challenge facility (hard)
	const FACILITY_HOENN_9 ; challenge facility (hard)
	const TOWER_ELITE_1 ; Battle Tower (random team)
	const TOWER_ELITE_2 ; Battle Tower (random team)
	const DALTON
	const ROWAN
	const FELIX
	const BRAM
	const CORWIN
	const EZRA
	const ROSSOLON_TD
	const ROSSOLON_VR
	const CHAOS_TD
	const CHAOS_VR
	const KYLE_TD
	const KYLE_VR
	const STOP_COOLTRAINERM_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_COOLTRAINERM_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_COOLTRAINERM_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass COOLTRAINERF ; 1c
	const GWEN
	const FRAN
	const KATE
	const IRENE
	const KELLY
	const BETH
	const MEGAN
	const CAROL
	const QUINN
	const JENN
	const CARA
	const MARINA1
	const MARINA2
	const MARINA3
	const PETALBURG_MARY
	const PETALBURG_JODY
	const WEEKDAY_MONICA
	const WEEKDAY_TUSCANY
	const WEEKDAY_FRIEDA
	const EVERGRANDE_DUNGEON_F1
	const EVERGRANDE_DUNGEON_F2
	const EVERGRANDE_DUNGEON_F3
	const EVERGRANDE_DUNGEON_F4
	const EVERGRANDE_DUNGEON_F5
	const EVERGRANDE_DUNGEON_F6
	const EVERGRANDE_DUNGEON_F7
	const EVERGRANDE_DUNGEON_F8
	const EVERGRANDE_DUNGEON_F9
	const FACILITY_KANTO_6 ; challenge facility (intermediate)
	const FACILITY_JOHTO_9 ; challenge facility (hard)
	const TOWER_ELITE_3 ; Battle Tower (random team)
	const TOWER_ELITE_4 ; Battle Tower (random team)
	const HELENA
	const IVY
	const SELENE
	const MARLA
	const YVONNE
	const NOELLE
	const MARINA_TD
	const EMMY_TD
	const EMMY_VR
	const STOP_COOLTRAINERF_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_COOLTRAINERF_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_COOLTRAINERF_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass BEAUTY ; 1d
	const VICTORIA
	const SAMANTHA
	const CASSIE
	const JULIA
	const VALERIE
	const OLIVIA
	const ROUTE104_CINDY
	const ROUTE109_HAILEY
	const ROUTE109_LOLA
	const ROUTE112_SHAYLA
	const ROUTE120_CLARISSA
	const ROUTE120_ANGELICA
	const SOOTOPOLIS_CONNIE
	const SOOTOPOLIS_TIFFANY
	const SOOTOPOLIS_OLIVIA
	const SOOTOPOLIS_BRIDGET
	const FACILITY_JOHTO_5 ; challenge facility (intermediate)
	const TOWER_ELITE_7 ; Battle Tower (random team)
	const RUN_FAY ; a Crystal Mirage boss

	trainerclass POKEMANIAC ; 1e
	const LARRY
	const ANDREW
	const CALVIN
	const SHANE
	const BEN
	const BRENT1
	const RON
	const ETHAN
	const ISSAC
	const DONALD
	const ZACH
	const MILLER
	const ROUTE113_WYATT
	const ROUTE114_STEVE
	const ROUTE119_DONALD
	const ROUTE119_TAYLOR
	const ROUTE119_BRENT
	const ROUTE120_JEFFREY
	const STOP_POKEMANIAC_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_POKEMANIAC_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_POKEMANIAC_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass GRUNTM ; 1f
	const GRUNTM_EASY
	const GRUNTM_MEDIUM
	const GRUNTM_HARD
	const GRUNTM_6
	const GRUNTM_9
	const GRUNTM_10
	const GRUNTM_11
	const GRUNTM_13
	const GRUNTM_15
	const GRUNTM_16
	const GRUNTM_18
	const GRUNTM_20
	const GRUNTM_21
	const GRUNTM_25
	const GRUNTM_28
	const GRUNTM_31
	const MOON_GRUNT1
	const MOON_GRUNT2
	const SAFARI_GRUNT2
	const SAFARI_GRUNT3
	const SAFARI_GRUNT4
	const SAFARI_GRUNT5
	const SAFARI_GRUNT6
	const SAFARI_GRUNT7
	const RUSTTURF_GRUNT2
	const MAUVILLE_GRUNT1
	const MAUVILLE_GRUNT3
	const MAUVILLE_GRUNT4
	const ROUTE121_GRUNT2
	const PYRE_GRUNT1
	const PYRE_GRUNT2
	const PYRE_GRUNT3
	const PYRE_GRUNT4

	trainerclass GENTLEMAN ; 20
	const PRESTON
	const EDWARD
	const GREGORY
	const ALFRED
	const MOSSDEEP_CLIFF
	const MOSSDEEP_NATE
	const FACILITY_KANTO_5 ; challenge facility (intermediate)
	const FACILITY_JOHTO_8 ; challenge facility (hard)
	const TOWER_ELITE_8 ; Battle Tower (random team)

	trainerclass SKIER ; 21
	const ROXANNE
	const CLARISSA
	const MIRA
	const TASHA
	const SHOAL_CAVE_STELLA
	const STOP_SKIER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SKIER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SKIER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass TEACHER ; 22
	const COLETTE
	const HILLARY
	const SHIRLEY
	const JESS1
	const JESS2
	const KLUTCH1
	const KLUTCH2
	const KLUTCH3
	const SOOTOPOLIS_DAPHNE
	const SOOTOPOLIS_BRIANNA
	const FACILITY_JOHTO_3 ; challenge facility intro
	const FACILITY_HOENN_3 ; challenge facility intro
	const JESS_TD
	const STOP_TEACHER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_TEACHER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_TEACHER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass SABRINA ; 23
	const SABRINA1
	const SABRINA2
	const SABRINA3
	const RUN_SABRINA ; a Crystal Mirage boss
	const RUN_SABRINA_MEGA ; the same with its Mega

	trainerclass BUG_CATCHER ; 24
	const DON
	const ROB
	const ED
	const WADE
	const BUG_CATCHER_BENNY
	const AL
	const JOSH
	const ARNIE
	const KEN
	const DOUG
	const WAYNE
	const MAUVILLE_ANGELO
	const ROUTE102_RICK
	const PETALBURGWOODS_LYLE
	const PETALBURGWOODS_JAMES
	const ROUTE116_JOSE
	const ROUTE117_DEREK
	const MOON_KENT
	const MOON_ROBBY
	const ROUTE119_KENT
	const ROUTE119_GREG
	const ROUTE119_DOUG
	const STOP_BUG_CATCHER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BUG_CATCHER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BUG_CATCHER_4 ; a Crystal Mirage stop trainer (4 Pokémon)
	const RUN_ARLO ; a Crystal Mirage boss

	trainerclass FISHER ; 25
	const JUSTIN
	const RALPH
	const ARNOLD
	const KYLE
	const HENRY
	const MARVIN
	const TULLY
	const ANDRE
	const RAYMOND
	const WILTON
	const EDGAR
	const JONAH
	const MARTIN
	const STEPHEN
	const BARNEY
	const SCOTT
	const ROUTE104_DARIAN
	const ROUTE104_IVAN
	const ROUTE105_NED
	const ROUTE105_ELLIOT
	const ROUTE110_DALE
	const ROUTE118_BARNY
	const ROUTE114_NOLAN
	const ROUTE114_KAI
	const ROUTE114_CLAUDE
	const ROUTE119_CHRIS
	const ROUTE124_CARLOS
	const STOP_FISHER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_FISHER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_FISHER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass SWIMMERM ; 26
	const HAROLD
	const RANDALL
	const GEORGE
	const BERKE
	const KIRK
	const MATHEW
	const JEROME
	const SETH
	const PARKER
	const ROUTE108_TONY
	const ROUTE108_DARRIN
	const ROUTE124_DECLAN
	const ROUTE125_LAMAR
	const STOP_SWIMMERM_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SWIMMERM_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SWIMMERM_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass SWIMMERF ; 27
	const ELAINE
	const SUSIE
	const DENISE
	const KARA
	const WENDY	
	const NICOLE
	const NIKKI
	const ROUTE108_DENISE
	const ROUTE108_BETH
	const ROUTE124_GRACE
	const ROUTE125_TANYA
	const STOP_SWIMMERF_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SWIMMERF_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SWIMMERF_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass SAILOR ; 28
	const EUGENE
	const HUEY
	const TERRELL
	const KENT
	const ERNEST
	const JEFF
	const GARRETT
	const KENNETH
	const STANLY
	const HARRY
	const DEWFORD_BRENDEN
	const ROUTE109_HUEY
	const ROUTE109_EDMOND
	const ROUTE109_RICKY
	const ROUTE109_CHANDLER
	const FACILITY_KANTO_4 ; challenge facility (intermediate)
	const FACILITY_JOHTO_7 ; challenge facility (hard)
	const ROUTE125_RUDY
	const ACCAD_TD
	const ACCAD_VR
	const STOP_SAILOR_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SAILOR_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SAILOR_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass SUPER_NERD ; 29
	const ERIC
	const SAM
	const TOM
	const PAT
	const SHAWN
	const TERU
	const HUGH
	const MARKUS
	const MOON_JOVAN
	const MOON_MIGUEL
	const FACILITY_JOHTO_4 ; challenge facility (intermediate)
	const STOP_SUPER_NERD_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SUPER_NERD_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SUPER_NERD_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass RIVAL2 ; 2a
	const RIVAL2_WC
	const RIVAL2_TD ; title defense

	trainerclass GUITARIST ; 2b
	const CLYDE
	const VINCENT
	const MAUVILLE_KIRK
	const MAUVILLE_SHAWN
	const ROUTE110_JOSEPH
	const ROUTE119_FABIAN
	const FACILITY_HOENN_4 ; challenge facility (intermediate)
	const BARTO_TD
	const BARTO_VR
	const STOP_GUITARIST_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_GUITARIST_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_GUITARIST_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass HIKER ; 2c
	const ANTHONY
	const BENJAMIN
	const ERIK
	const PARRY
	const BAILEY
	const TIM
	const NOLAND
	const SIDNEY
	const KENNY
	const JIM
	const RUSTBORO_MARC
	const ROUTE116_CLARK
	const ROUTE116_DEVAN
	const LAVARIDGE_ELI
	const MOON_MARCOS	
	const GARTH
	const STOP_HIKER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_HIKER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_HIKER_4 ; a Crystal Mirage stop trainer (4 Pokémon)
	const RUN_BRONT ; a Crystal Mirage boss

	trainerclass BIKER ; 2d
	const DWAYNE
	const HARRIS
	const ZEKE
	const CHARLES
	const RILEY
	const JOEL
	const GLENN
	const STOP_BIKER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BIKER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BIKER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass BLAINE ; 2e
	const BLAINE1
	const BLAINE2
	const BLAINE3
	const RUN_BLAINE ; a Crystal Mirage boss

	trainerclass BURGLAR ; 2f
	const DUNCAN
	const EDDIE
	const COREY
	const STOP_BURGLAR_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BURGLAR_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BURGLAR_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass FIREBREATHER ; 30
	const OTIS
	const BURT
	const BILL
	const WALT
	const RAY
	const LYLE
	const LAVARIDGE_JEFF
	const LAVARIDGE_JACE
	const LAVARIDGE_COLE
	const LAVARIDGE_AXLE
	const LAVARIDGE_KEEGAN
	const ROUTE111_HAYDEN
	const ROUTE112_BRYANT
	const ROUTE114_BERNIE
	const ROUTE119_DAYTON
	const STOP_FIREBREATHER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_FIREBREATHER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_FIREBREATHER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass JUGGLER ; 31
	const IRWIN
	const FRITZ
	const HORTON

	trainerclass BLACKBELT_T ; 32
	const KENJI
	const NOB
	const KIYO
	const LUNG
	const WAI
	const DEWFORD_TAKAO
	const DEWFORD_CRISTIAN
	const FACILITY_KANTO_8 ; challenge facility (hard)
	const TOWER_ELITE_5 ; Battle Tower (random team)
	const HIRO
	const STOP_BLACKBELT_T_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BLACKBELT_T_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BLACKBELT_T_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass EXECUTIVEM ; 33
	const EXECUTIVEM_1
	const EXECUTIVEM_2
	const EXECUTIVEM_3
	const EXECUTIVEM_4
	const EXECUTIVEM_5
	const ARCHER_TD

	trainerclass PSYCHIC_T ; 34
	const NATHAN
	const FRANKLIN
	const HERMAN
	const FIDEL
	const GREG
	const NORMAN
	const MARK
	const PHIL
	const RICHARD
	const GILBERT
	const JARED
	const RODNEY
	const ROUTE110_EDWARD
	const MOSSDEEP_PRESTON
	const MOSSDEEP_BLAKE
	const MOSSDEEP_NICHOLAS
	const MOSSDEEP_VIRGIL
	const FRANKLIN2
	const JARED2
	const FACILITY_KANTO_7 ; challenge facility (hard)
	const TOWER_ELITE_6 ; Battle Tower (random team)
	const DAVE_TD
	const DAVE_VR
	const STOP_PSYCHIC_T_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_PSYCHIC_T_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_PSYCHIC_T_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass PICNICKER ; 35
	const KIM
	const CINDY
	const HOPE
	const SHARON
	const DEBRA
	const HEIDI
	const TANYA
	const ROUTE117_MARIA
	const ROUTE117_MELINA
	const ROUTE111_CELINA
	const ROUTE111_BIANCA
	const ROUTE111_IRENE
	const FORTREE_ASHLEY
	const ROUTE112_CAROL
	const ROUTE113_MADELINE
	const ROUTE113_SOPHIE
	const ROUTE114_CHARLOTTE
	const ROUTE114_NANCY
	const ROUTE114_ANGELINA
	const DESERT_HEIDI	
	const DESERT_CELIA
	const FACILITY_HOENN_2 ; challenge facility intro
	const STOP_PICNICKER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_PICNICKER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_PICNICKER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	
	trainerclass CAMPER ; 36
	const IVAN
	const BARRY
	const LLOYD
	const DEAN
	const JERRY
	const QUENTIN
	const ROUTE104_WINSTON
	const ROUTE117_DYLAN
	const ROUTE108_CAMRON
	const ROUTE111_TYRON
	const FORTREE_FLINT
	const ROUTE112_LARRY
	const ROUTE113_JAYLEN
	const ROUTE113_LUNG
	const ROUTE113_LAWRENCE
	const ROUTE114_SHANE
	const DESERT_BEAU
	const DESERT_BRANDEN
	const FACILITY_KANTO_3 ; challenge facility intro
	const STOP_CAMPER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_CAMPER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_CAMPER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass EXECUTIVEF ; 37
	const EXECUTIVEF_1
	const EXECUTIVEF_2
	const SAFARI_EXECUTIVEF
	const MAUVILLE_EXECUTIVEF
	const DESERT_JANE
	const JANE_TD
	const PETRA_TD

	trainerclass SAGE ; 38
	const CHOW
	const NICO
	const JIN
	const TROY
	const JEFFREY
	const PING
	const EDMOND
	const NEAL
	const LI
	const GAKU
	const MASA
	const KOJI
	const TOWER_ELITE_9 ; Battle Tower (random team)
	const STOP_SAGE_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_SAGE_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_SAGE_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass MEDIUM ; 39
	const MARTHA
	const GRACE
	const REBECCA
	const DORIS
	const ROUTE117_BRANDI
	const REBECCA2
	const DORIS2
	const STOP_MEDIUM_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_MEDIUM_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_MEDIUM_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass BOARDER ; 3a
	const RONALD
	const BRAD
	const DOUGLAS
	const BRODY
	const PIKE
	const SHOAL_CAVE_KENT
	const JEFF_TD
	const JEFF_VR
	const STOP_BOARDER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BOARDER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BOARDER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass POKEFANM ; 3b
	const WILLIAM
	const ROBERT
	const JOSHUA
	const BRANDON
	const JEREMY
	const COLIN
	const ALEX
	const ROUTE117_ISAAC
	const ROUTE110_EDWIN
	const STOP_POKEFANM_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_POKEFANM_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_POKEFANM_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass KIMONO_GIRL ; 3c
	const NAOKO
	const SAYO
	const ZUKI
	const KUNI
	const MIKI
	const NAOKOANDZUKI ; title defense
	const RUN_MINA ; a Crystal Mirage boss

	trainerclass TWINS ; 3d
	const AMYANDMAY1
	const ANNANDANNE1
	const JOANDZOE1
	const MEGANDPEG1
	const LEAANDPIA1
	const ROUTE104_GINAMIA
	const ROUTE117_ANNAMEG
	const ROUTE108_LISARIA
	const ROUTE113_TORITIA
	const AMYANDMAY2 ; title defense

	trainerclass POKEFANF ; 3e
	const GEORGIA
	const JAIME
	const ROUTE117_LYDIA
	const SOOTOPOLIS_ANNIKA
	const SOOTOPOLIS_BETHANY

	trainerclass RED ; 3f
	const RED1
	const CHAMP_RED ; a Crystal Mirage Champion

	trainerclass BLUE ; 40
	const BLUE1

	trainerclass OFFICER ; 41
	const KEITH
	const DIRK

	trainerclass GRUNTF ; 42
	const GRUNTF_3
	const GRUNTF_4
	const GRUNTF_5
	const AMAYA1
	const AMAYA2
	const AMAYA3
	const SAFARI_GRUNTF2
	const SAFARI_GRUNTF3
	const MAUVILLE_GRUNTF2
	const MAUVILLE_GRUNTF3
	const ROUTE121_GRUNTF2
	const PYRE_GRUNTF1
	const PYRE_GRUNTF4

	trainerclass MYSTICALMAN ; 43
	const EUSINE
	const EUSINE2
	const EUSINE3

	trainerclass LINK_KRIS ; 44
	const LINK_KRIS1

	trainerclass LEADERROXANNE 
	const ROXANNE1
	const ROXANNE2
	const ROXANNE3
	const RUN_ROXANNE ; a Crystal Mirage boss

	trainerclass BRAWLY
	const BRAWLY1
	const BRAWLY2
	const BRAWLY3
	const RUN_BRAWLY ; a Crystal Mirage boss
	const RUN_BRAWLY_MEGA ; the same with its Mega

	trainerclass WATTSON
	const WATTSON1
	const WATTSON2
	const WATTSON3
	const RUN_WATTSON ; a Crystal Mirage boss

	trainerclass FLANNERY
	const FLANNERY1
	const FLANNERY2
	const FLANNERY3
	const RUN_FLANNERY ; a Crystal Mirage boss
	const RUN_FLANNERY_MEGA ; the same with its Mega

	trainerclass LEADERNORMAN
	const NORMAN1
	const NORMAN2
	const NORMAN3
	const RUN_NORMAN ; a Crystal Mirage boss

	trainerclass WINONA
	const WINONA1
	const WINONA2
	const WINONA3
	const RUN_WINONA ; a Crystal Mirage boss

	trainerclass TATELIZA
	const TATELIZA1
	const TATELIZA2
	const TATELIZA3
	const TATELIZA_TD ; title defense
	const RUN_TATE_LIZA ; a Crystal Mirage boss
	const RUN_TATE_LIZA_MEGA ; the same with its Mega

	trainerclass WALLACE
	const WALLACE1
	const WALLACE2
	const RUN_WALLACE ; a Crystal Mirage boss

	trainerclass ELITESIDNEY
	const SIDNEY1
	const SIDNEY2
	const RUN_SIDNEY ; a Crystal Mirage boss
	const RUN_SIDNEY_MEGA ; the same with its Mega

	trainerclass PHOEBE
	const PHOEBE1
	const PHOEBE2
	const RUN_PHOEBE ; a Crystal Mirage boss
	const RUN_PHOEBE_MEGA ; the same with its Mega

	trainerclass GLACIA
	const GLACIA1
	const GLACIA2
	const RUN_GLACIA ; a Crystal Mirage boss
	const RUN_GLACIA_MEGA ; the same with its Mega

	trainerclass DRAKE
	const DRAKE1
	const DRAKE2
	const RUN_DRAKE ; a Crystal Mirage boss
	const RUN_DRAKE_MEGA ; the same with its Mega

	trainerclass STEVEN
	const STEVEN1
	const STEVEN2
	const STEVEN3
	const CHAMP_STEVEN ; a Crystal Mirage Champion
	const RUN_STEVEN ; a Crystal Mirage boss
	const RUN_STEVEN_MEGA ; the same with its Mega

	trainerclass BATTLE_GIRL
	const DEWFORD_JOCELYN
	const LAVARIDGE_DANIELLE
	const ROUTE117_AISHA
	const ROUTE120_CALLIE
	const FACILITY_HOENN_5 ; challenge facility (intermediate)
	const TOWER_ELITE_10 ; Battle Tower (random team)
	const STOP_BATTLE_GIRL_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_BATTLE_GIRL_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_BATTLE_GIRL_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass RANGERM
	const AARON1
	const AARON2
	const AARON3
	const SAFARI_ELI
	const SAFARI_RANDAL
	const SAFARI_STEVEN
	const ROUTE119_TAKASHI
	const ROUTE119_HIDEO
	const ROUTE120_RILEY
	const ROUTE120_LORENZO
	const ROUTE120_KEIGO
	const TREETOP_TRIAL1
	const TOWER_ELITE_11 ; Battle Tower (random team)
	const TOWER_HEAD ; Battle Tower head (battle 49)
	const STOP_RANGERM_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_RANGERM_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_RANGERM_4 ; a Crystal Mirage stop trainer (4 Pokémon)
	const RUN_DUNE ; a Crystal Mirage boss
	const RUN_DUNE_MEGA ; the same with its Mega

	trainerclass RANGERF
	const SAFARI_MONICA
	const SAFARI_TINA
	const SAFARI_RACHAEL
	const ROUTE119_DANI
	const ROUTE120_JENNA
	const FACILITY_HOENN_8 ; challenge facility (hard)
	const TOWER_ELITE_12 ; Battle Tower (random team)
	const STOP_RANGERF_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_RANGERF_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_RANGERF_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass EXPLORER
	const ROUTE105_FOSTER
	const ROUTE105_ANDRES
	const SAFARI_JOEY
	const SAFARI_ROSS
	const SAFARI_CHANDLER
	const RANDOM_TEST
	const DESERT_DUSTY	
	const DESERT_BRYAN
	const ROUTE120_CHIP
	const ROUTE120_DALE
	const STOP_EXPLORER_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_EXPLORER_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_EXPLORER_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass PSYCHIC_F
	const MOSSDEEP_MAURA
	const MOSSDEEP_SAMANTHA
	const MOSSDEEP_MACEY
	const MOSSDEEP_KATHLEEN
	const MOSSDEEP_SYLVIA
	const MOSSDEEP_HANNAH
	const FACILITY_HOENN_7 ; challenge facility (hard)
	const STOP_PSYCHIC_F_2 ; a Crystal Mirage stop trainer (2 Pokémon)
	const STOP_PSYCHIC_F_3 ; a Crystal Mirage stop trainer (3 Pokémon)
	const STOP_PSYCHIC_F_4 ; a Crystal Mirage stop trainer (4 Pokémon)

	trainerclass AGATHA
	const AGATHA1
	const AGATHA2
	const AGATHA3
	const CHAMP_AGATHA ; a Crystal Mirage Champion
	const RUN_AGATHA ; a Crystal Mirage boss
	const RUN_AGATHA_MEGA ; the same with its Mega

	trainerclass LORELEI
	const LORELEI1
	const LORELEI2
	const LORELEI3
	const RUN_LORELEI ; a Crystal Mirage boss
	const RUN_LORELEI_MEGA ; the same with its Mega

	trainerclass FERGUS
	const FERGUS1
	const RUN_FERGUS ; a Crystal Mirage boss

	trainerclass NEESHA
	const NEESHA1

	trainerclass LILY
	const LILY1
	const LILY2

	trainerclass GUY
	const GUY1
	const RUN_GUY ; a Crystal Mirage boss

	trainerclass GIOVANNI
	const WC_GIOVANNI
	const GIOVANNI_TD

	trainerclass WALLY
	const WALLY1
	const WALLY2
	const WALLY3
	const WALLY4
	const WALLY5
	const WALLY6
	const WC_WALLY
	const WALLY_TD ; title defense
	const CHAMP_WALLY ; a Crystal Mirage Champion

	trainerclass GREEN
	const GREEN1
	const GREEN2
	const GREEN3
	const GREEN4
	const WC_GREEN
	const GREEN5
	const GREEN6
	const GREEN_TD ; title defense
	const CHAMP_GREEN ; a Crystal Mirage Champion

	trainerclass ELM
	const ELM1

	trainerclass BIRCH
	const BIRCH1

	trainerclass NURSE
	const NURSE1

; duo classes (Nov 2026): one party, two NPCs; always DOUBLES

	trainerclass COUPLE
	const TEDANDERIN
	const ROLFANDLIZ
	const TODDANDGINA
	const ELIANDBREE
	const SYANDTIFF
	const NEDANDIVY
	const SIDANDEDNA
	const TYANDMAE
	const EDANDGABBY
	const DREWANDBEC
	const LIAMANDMIA

	trainerclass SWIMMERS
	const SAMANDPAM
	const CALANDKAY
	const TUCKANDDI
	const CAMANDLIV
	const KIPANDNIA
	const RIOANDMEL
	const LUANDIMA
	const DIANAANDBO
	const KAIANDLEA

	trainerclass ACE_DUO
	const NICKANDEM
	const ABEANDLOIS
	const ALANDCYBIL
	const JAKEANDJOY
	const BOANDREENA
	const LEONANDJEN
	const MIKEANDLIA
	const RAYANDLORI
	const KAIANDRIN ; title defense

	trainerclass RANGERS
	const YASUANDRAE
	const JACKANDKAT

	trainerclass FIGHTERS
	const KAIANDMEI
	const LAOANDRIN
	const LAURAANDTY

	trainerclass BIRDERS
	const JEDANDLOU
	const THEOANDDEN
	const RAYANDBRET
	const ROBANDBOB
	const JAREDANDED

	trainerclass HIKERS
	const DANANDRUSS
	const PHILANDLEO
	const MIKEANDTIM
	const GUSANDTED
	const TRENTANDIKE
	const LENANDLUKE

	trainerclass POKEFANS
	const HALANDBEV
	const ALANDRUTH
	const MOANDFLO
	const REXANDANN
	const VICANDCAT
	const KALANDISA

	trainerclass PUPILS
	const KENANDAMY
	const CHADANDANA
	const JOANDIRIS
	const JOEANDLARA
	const JONANDBEA
	const ALANDTIANA
	const JOEYANDJAN
	const BENANDZOE
	const DALEANDSAL
	const BENANDVIV

	trainerclass GRUNTS
	const GRUNTS_WELL
	const GRUNTS_HIDEOUT
	const GRUNTS_RADIO2F
	const GRUNTS_RADIO3F
	const GRUNTS_WAREHOUSE
	const GRUNTS_MTMOON
	const GRUNTS_SAFARI_S
	const GRUNTS_SAFARI_W
	const GRUNTS_RUSTURF
	const GRUNTS_ROUTE121
	const GRUNTS_MAUVILLE
	const ELITES_MTPYRE

DEF KRIS EQU __trainer_class__

DEF NUM_TRAINER_CLASSES EQU __trainer_class__ - 1

const_def
const PSYCHIC_EASY
const PSYCHIC_MEDIUM
const PSYCHIC_HARD
const TRIAL_EASY
const ROCKET_EASY
const ROCKET_MEDIUM
const ROCKET_HARD
const BIRDS_EASY
const LITTLE_CUP_EASY_KANTO
const STANDARD_CUP
const SINGLETON_CUP
const ELITE_TOWER ; the Battle Tower
const STOP_FOREST ; Crystal Mirage stop trainers (forest theme)
const STOP_MEADOW ; Crystal Mirage stop trainers (meadow theme)
const STOP_COAST ; Crystal Mirage stop trainers (coast theme)
const STOP_CAVE ; Crystal Mirage stop trainers (cave theme)
const STOP_VOLCANO ; Crystal Mirage stop trainers (volcano theme)
const STOP_SNOWFIELD ; Crystal Mirage stop trainers (snowfield theme)
const STOP_RUINS ; Crystal Mirage stop trainers (ruins theme)
const STOP_PEAK ; Crystal Mirage stop trainers (peak theme)
INCLUDE "game/constants/stop_list_constants.asm"
INCLUDE "game/constants/boss_pool_constants.asm"
DEF NUM_RANDOM_PARTY_LISTS EQU const_value
