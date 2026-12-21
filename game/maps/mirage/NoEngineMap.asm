; Labels the engine names (game/constants/engine_map_constants.asm) for maps this
; game doesn't have.

NoEngineMapScript::
	end

NoTitleDefenseTexts::
	rept NUM_TITLE_CHALLENGERS * 3
	dw NoTitleDefenseText
	endr

NoTitleDefenseText:
	text_end
