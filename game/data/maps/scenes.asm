MACRO scene_var
; map, variable
	map_id \1
	dw \2
ENDM

MapScenes::
	scene_var NODE_MAP,         wNodeMapSceneID
	scene_var STOP_PLACEHOLDER, wStopPlaceholderSceneID
	scene_var HUB_SHORE,        wHubShoreSceneID
	db -1 ; end
