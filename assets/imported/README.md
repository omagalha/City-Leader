# Imported game resources

Source: https://github.com/dfilitto/RecursosParaJogos

Directly useful in City Leader:

- `weather/rain`: raindrop and splash sprites. `scenes/RainOverlay.tscn` uses `Raindrop.png` and `Splash.png`, turns on during flood events, and darkens the scene as the flood gets worse.
- `buildings/tower_defense`: tower defense structure sprites and tilesheets. `CityRenderer` now uses these for the build mode preview and player-placed structures.
- `tilesets/kenney_sokobanpack`: Kenney sokoban sprites, useful for grid objects, crates, obstacles, and city props.
- `characters/boneco_dfilitto`: sequential character frames that can be used as a citizen animation base.
- `characters/filitinho`: idle, run, jump, attack, and GIF samples for citizen prototype animation.

Study/reference material:

- `assets/reference/TopDown_Tank_Atack`: top-down movement reference.
- `assets/reference/Racing_game`: vehicle movement and sprite reference.
- `assets/reference/CorridaMaluca`: vehicle movement and sprite reference.

The reference folder has `.gdignore` so Godot does not import everything as production content.
