extends RefCounted

## Common adapter for extracted systems. Modules never own the game state or scene tree;
## they operate through the GameRoot facade passed by GameBootstrapService.
var _game: Variant = null

func configure(game: Variant) -> void:
	_game = game
