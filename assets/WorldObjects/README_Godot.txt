EKSPRES RAJANG LOGISTICS — NPC & BUILDING ASSET PACK
4 weather editions: Normal, LowWater (dry and warm), HighWater (cool wet-season), Stormy (blue night).
12 NPCs per edition, static front-facing idle pose, 32x32 px each.
9 structures per edition, individually sized on multiples of the 32px grid.
PNG transparent backgrounds. The atlas sheets and individual PNGs use identical coordinates and dimensions for all 4 editions.

IMPORT IN GODOT:
1. Copy desired season folder to res://assets/...
2. For NPCs and buildings as separate objects, drag an individual PNG into a Sprite2D.
3. Set Texture Filter to Nearest. Match existing terrain scale (2,2) if desired.
4. For a common NPC TileSet atlas use NPC_Atlas.png, region size 32x32, margins/separation 0.
5. Buildings are multi-cell sprites; use their individual PNGs or select multi-cell atlas regions from Sprite_Regions.json. Do not auto-create each individual 32px fragment as a separate building.
6. To swap weather while keeping coordinates, replace matching texture files or use script to select the desired path. Do not alter node position/scale.
7. Configure collisions, NPC dialogue, animations, flood water, rain, lightning and lighting in your actual project. They are not coded in this pack.

BUILDING LIST AND SIZES
Hospital : 96 x 96 px, atlas region 0, 0, 96, 96
School : 128 x 96 px, atlas region 128, 0, 128, 96
Longhouse : 128 x 64 px, atlas region 256, 32, 128, 64
Sibu_Jetty : 64 x 96 px, atlas region 32, 96, 64, 96
Provision_Shop : 64 x 64 px, atlas region 160, 128, 64, 64
Cargo_Warehouse : 96 x 96 px, atlas region 256, 96, 96, 96
Stilt_House : 64 x 64 px, atlas region 32, 224, 64, 64
Community_Hall : 96 x 96 px, atlas region 128, 192, 96, 96
Fuel_Station : 96 x 64 px, atlas region 256, 224, 96, 64
