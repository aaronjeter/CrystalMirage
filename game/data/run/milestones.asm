; The milestones' names, as Celebi says them on the hub and the shrine lists them, and
; what each gives, as the shrine says it (MILESTONE_* order). A name: one row of up to 16
; characters. A gift: two rows of up to 18.

MilestoneNames:
	table_width 2
	dw .FirstRun
	dw .Stage5
	dw .WildBoss
	dw .Champion
	dw .ThreeStarters
	dw .ClassicWin
	dw .ThreeWins
	dw .Finale
	dw .DragonsPath
	dw .Endless1
	dw .Endless2
	assert_table_length NUM_MILESTONES

.FirstRun:      db "A first run@"
.Stage5:        db "Reached stage 5@"
.WildBoss:      db "Beat a wild boss@"
.Champion:      db "Champion beaten@"
.ThreeStarters: db "Three partners@"
.ClassicWin:    db "A classic win@"
.ThreeWins:     db "Three wins@"
.Finale:        db "Mew and Celebi@"
.DragonsPath:   db "Dragon's Path@"
.Endless1:      db "Endless stage 15@"
.Endless2:      db "Endless stage 25@"

MilestoneGifts:
	table_width 2
	dw .FirstRun
	dw .Stage5
	dw .WildBoss
	dw .Champion
	dw .ThreeStarters
	dw .ClassicWin
	dw .ThreeWins
	dw .Finale
	dw .Secret ; MILESTONE_DRAGONS_PATH
	dw .Secret ; MILESTONE_ENDLESS_1
	dw .Secret ; MILESTONE_ENDLESS_2
	assert_table_length NUM_MILESTONES

.FirstRun:
	db   "Celebi keeps your"
	next "run record.@"
.Stage5:
	db   "Start a run with a"
	next "favourite.@"
.WildBoss:
	db   "More wild bosses"
	next "on the map.@"
.Champion:
	db   "Endless runs; new"
	next "partners, a boon.@"
.ThreeStarters:
	db   "Better item picks;"
	next "four new partners.@"
.ClassicWin:
	db   "The Dragon's Path"
	next "on Mew's board.@"
.Finale:
	db   "A legendary start"
	next "on Mew's board.@"
.ThreeWins:
	db   "Celebi and Mew ask"
	next "for one more game.@"
.Secret:
	db   "Still a secret.@"
