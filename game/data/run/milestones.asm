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
	dw .Endless1
	dw .Endless2
	assert_table_length NUM_MILESTONES

.FirstRun:
	db   "Celebi keeps your"
	next "run record.@"
.Stage5:
	db   "A starting boon;"
	next "your favourites.@"
.WildBoss:
	db   "More wild bosses;"
	next "a starting item.@"
.Champion:
	db   "More boons; three"
	next "new partners.@"
.ThreeStarters:
	db   "Better item picks;"
	next "four new partners.@"
.ClassicWin:
	db   "The Haggler boon;"
	next "the Dragon's Path.@"
.Finale:
	db   "A legendary start"
	next "on Mew's board.@"
.ThreeWins:
	db   "Celebi and Mew ask"
	next "for one more game.@"
.Secret:
	db   "Still a secret.@"
.Endless1:
	db   "The Pedigree boon.@"
.Endless2:
	db   "A Reroll Token to"
	next "start with.@"
