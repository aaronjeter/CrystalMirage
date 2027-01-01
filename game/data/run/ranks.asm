; The trial ranks' tables, from the ladder in game/constants/trial_ranks.asm.

TrialRankPoints:
; the points each rank is reached at
	table_width 1
for n, 1, NUM_TRIAL_RANKS + 1
	db TRIAL_RANK_{d:n}_POINTS
endr
	assert_table_length NUM_TRIAL_RANKS

TrialRanksLater:
; TRUE: what the rank gives isn't in the game yet
	table_width 1
for n, 1, NUM_TRIAL_RANKS + 1
	db TRIAL_RANK_{d:n}_LATER
endr
	assert_table_length NUM_TRIAL_RANKS

TrialRankNames:
	table_width 2
for n, 1, NUM_TRIAL_RANKS + 1
	dw .Name{d:n}
endr
	assert_table_length NUM_TRIAL_RANKS

for n, 1, NUM_TRIAL_RANKS + 1
.Name{d:n}: db "{TRIAL_RANK_{d:n}_NAME}@"
	assert @ - .Name{d:n} <= 13 + 1, "a rank's name is too long"
endr

TrialRankGifts:
	table_width 2
for n, 1, NUM_TRIAL_RANKS + 1
	dw .Gift{d:n}
endr
	assert_table_length NUM_TRIAL_RANKS

for n, 1, NUM_TRIAL_RANKS + 1
.Gift{d:n}:
	db   "{TRIAL_RANK_{d:n}_ROW_1}"
	next "{TRIAL_RANK_{d:n}_ROW_2}@"
endr
