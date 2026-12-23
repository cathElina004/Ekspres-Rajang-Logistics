EKSPRES RAJANG LOGISTICS — PLANT ASSET PACK
20 original vegetation types in 4 weather palettes (80 individual transparent PNG sprites).
Normal, LowWater (drier golden foliage), HighWater (wet green), Stormy (darker cool foliage).
All versions share dimensions and atlas coordinates, so texture swaps preserve placement.
Native sprite sizes: multiples of 32 px, ranging from 32 x 32 to 96 x 96.

GODOT - SPRITE2D (recommended for your existing scene):
1. Extract the ZIP somewhere outside the project.
2. Copy the Plants folder into your Godot project assets folder.
3. From res://assets/Plants/LowWater/Sprites, drag a PNG onto your viewport.
4. Set Texture Filter to Nearest. Start with Scale (2,2), adjust for relative plant sizes.
5. Parent Vegetation (Node2D) at Scale (1,1). Set Z Index 1 or higher where needed.
6. Swap the texture to the PNG with the same name in another weather folder to preserve placement.

GODOT - TILEMAPLAYER (optional):
1. With Plants in res://assets/Plants/, create a Vegetation TileMapLayer.
2. Assign desired weather's *_Plants.tres to its Tile Set field.
3. Set TileMapLayer scale (2,2) if your terrain is scaled (2,2); filter Nearest.
4. Paint the defined whole plants with one click. Each plant is a 32px-based multi-cell atlas region.
5. Four TileSets share the same atlas source ID and tile coordinates. Swap the resource to change weather.
6. If using raw PNG atlas rather than .tres, use TileSetAtlasSource texture region size 32 x 32 and Plant_Regions.json to configure full multi-cell regions. Do NOT split large plants into 32px fragments.

No collisions, animation, weather effects or game logic included.
Water lily = water decoration; trees and land plants = land decoration.
Weather differences are palette and wetness highlights, not different plant shapes.
