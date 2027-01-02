; Saved game data in WRAMX banks 5 and 2: the save extension and wPlayerData2
; (event flags, Pokédex bits). Each game owns this layout. Included from ram/wram.asm.

SECTION "Save Extension", WRAMX, BANK[5]

; Saved to sSaveExtension (SRAM bank 0) with every save and loaded on Continue;
; zero in new games. Once a Crystal Mirage build is released, new data goes at the
; end, before the reserved bytes.
wSaveExtension::
; the run (cleared at a run's start)
wRunFlags:: db ; RUN_*_F bits
wRunSeed:: ds 4 ; the run seed: each stage's map, offers and boss rolls are rebuilt from it
wRunStage:: db ; the current stage
wRunNode:: db ; the node the player is on
wRunStageDone:: dw ; per node of the current stage, a bit: done
wRerollTokens:: db
wSkipTickets:: db
wRunRerolls:: dw ; rerolls used on the current stage's picks
wRunStageUpPending:: db ; stage-up events waiting (Egg hatches, happiness evolutions)
wRunExtras:: ds NUM_RUN_EXTRAS * RUN_EXTRA_LENGTH ; RUN_EXTRA_* entries
wCharmsOwned:: ds CHARMS_OWNED_LENGTH ; charm indexes, then their 2-bit levels
wRunBoons:: ; per RUNBOON_*, a bit: the run has the boon (CheckRunBoon). LBC's boon screens' bytes share them:
wBoonsOwned:: ds BOON_BYTES ; per BOON_*, a bit: the player has the boon
wBoonSlots:: ds MAX_BOON_SLOTS ; per slot: the BOON_* equipped there + 1, or 0 (empty)
	ds BOON_BYTES - MAX_BOON_SLOTS
	assert @ - wRunBoons == RUN_BOON_BYTES
wPactFlags:: db ; PACT_USED_F, HOURGLASS_USED_F
wMonotypeType:: db ; Monotype's type
wHomeTurfTerrain:: db ; Home Turf's terrain
wPyreUsed:: ds (NUM_RUN_EXTRAS + 7) / 8 ; per extras entry, a bit: used at the Pyre

; meta data (kept across runs)
wMilestones:: ds MILESTONE_BYTES
wMetaCounters:: ds META_COUNTER_BYTES
wChampionStarters:: ds CHAMPION_STARTER_BYTES
wFavourites:: ds FAVOURITE_BYTES
wRunStarters:: ds NUM_RUN_STARTERS ; per starter pick of the run under way: its MirageStarters entry + 1 (0: none)
wPassportStats:: ds NUM_PASSPORT_STATS * 2 ; PASSPORT_* counters (big-endian), up to 65535
wPassportSteps:: ds 3 ; steps taken (big-endian), up to 9999999
wPassportFallen:: dw ; Pokémon buried or released by Nuzlocke mode (big-endian)
wJournalSeen:: ds JOURNAL_SEEN_MISSIONS / 2 ; per mission, a nibble: the progress last announced (0: not started, else 1 + steps done)
wJournalSeen2:: ds 1 ; as wJournalSeen, for missions JOURNAL_SEEN_MISSIONS and JOURNAL_SEEN_MISSIONS + 1
wJournalSeen3:: ds 1 ; as wJournalSeen, for missions JOURNAL_SEEN_MISSIONS + 2 and + 3
	assert NUM_MISSIONS <= JOURNAL_SEEN_MISSIONS + 4, "wJournalSeen2 and wJournalSeen3 hold 4 missions"
wJournalUnread:: ds 4 ; flags: missions updated since the player last opened them (NEW)
	assert NUM_MISSIONS <= 32, "wJournalUnread holds 32 missions"
wJournalStatus:: ds JOURNAL_STATUS_MISSIONS / 4 ; per mission, 2 bits: JSTATUS_*
	assert NUM_MISSIONS <= JOURNAL_STATUS_MISSIONS
wJournalPinned:: db ; the pinned mission + 1 (0: none)
wJournalCounters:: ds NUM_JOURNAL_COUNTERS ; JournalCounters' counts (up to 255)
wStartMenuOrderSaved:: ds (NUM_START_MENU_SLOTS + 1) / 2 ; per slot, a nibble: the slot's entry xor the slot's index (all 0: the default order)
wFollowerPickupItem:: dw ; the item the following Pokémon picked up (an item index; 0: none)
wMonFlagsFormat:: db ; MON_FLAGS_FORMAT once the saved party-side Pokémon are up to date (UpgradeMonFlags)
wStandings:: ds NUM_STANDINGS ; per STANDING_*: its value, 0-255 (addstanding, checkstanding)
wBoardFlags:: db ; BOARD_*_F: the switches of Mew's challenge board
wTrialPoints:: db ; the trial points of every run (MAX_TRIAL_POINTS at most)
wTrialRankTold:: db ; the last trial rank Celebi has told the player about
wRunTrialPoints:: db ; the points the run has earned (told on the hub after it)
wRunTrialRank:: db ; 1 + the trial rank the run started at: what its pools have (MirageIsLocked); 0: everything
wBossThemesBeaten:: db ; a bit per STAGE_THEME_* whose boss was ever beaten (the hub's statues)
; new saved data goes here, before the reserved bytes
wSaveExtensionUsed::
	ds SAVE_EXTENSION_LENGTH - (wSaveExtensionUsed - wSaveExtension)
wSaveExtensionEnd::
	assert wSaveExtensionEnd - wSaveExtension == SAVE_EXTENSION_LENGTH


SECTION "Saved WRAM 2", WRAMX, BANK[2]
; Saved game data that doesn't fit in WRAMX bank 1. Saved and loaded with
; wPlayerData (see SavePlayerData); cleared on a new game.

wPlayerData2::
wEventFlags:: flag_array NUM_EVENTS ; read and written through EventFlagAction
wOptions3:: db ; unused options byte
wPokedexCaught:: flag_array NUM_SAVED_POKEMON
wEndPokedexCaught::

wPokedexSeen:: flag_array NUM_SAVED_POKEMON
wEndPokedexSeen::
wNuzlockeAreaFlags:: ds NUM_NUZLOCKE_AREA_BYTES ; read and written through FlagActionInPlayerData2
wFruitTreeFlags:: flag_array NUM_SAVED_FRUIT_TREES
wReservedSaveBytes:: ds 16 ; spare saved bytes for later features
wPlayerData2End::


SECTION "LBC Engine RAM", WRAMX, BANK[5]
; Variables of LBC features this game doesn't reach (the Battle Resort and Tower,
; League rematches, the title defense, the Vs Seeker). Engine code still names them;
; not saved.
wBattlePoints:: dw
wResortBestStreaks:: ds NUM_FACILITY_CATEGORIES
wResortStreaks:: ds 2
wTowerStreak:: dw
wTowerBestStreak:: dw
wTowerState:: db
wTowerTeam:: ds FACILITY_TEAM_SIZE * TOWER_TEAM_MON_LENGTH
wLeagueRematchWins:: ds NUM_LEAGUES
wHallOfFameCounts:: ds NUM_LEAGUES
wTitleDefenses:: dw
wTitleDefenseChallenger:: db
wVsSeekerCharge:: db
