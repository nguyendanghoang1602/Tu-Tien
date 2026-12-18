# Step 02 — Environment Design Document: Thanh Van Mountain - Outer Courtyard

## 1. Map Concept

**Thanh Van Mountain - Outer Courtyard** (`forest_training_ground.tscn`) is the first playable-world environment for *Cultivation_Game*. It depicts a peaceful, secluded martial training clearing situated in the ancient bamboo and pine woods outside a traditional Chinese Xianxia cultivation sect.

- **Atmosphere:** Serene, ancient, natural, and quietly mystical — combining lush mountain meadows, jade bamboo groves, ancient mountain pines, weathered stone masonry, a tranquil lotus pond, and glowing Daoist stone lanterns.
- **Focal Point:** A raised octagonal **Cultivation Stone Platform** engraved with a Taiji (Yin-Yang) emblem and antique-gold Bagua trim at the center of a weathered flagstone courtyard.
- **Gameplay Readiness:** Open walking and combat clearance around the central plaza, a generous winding southern entrance path, clear collision obstacles, and base-aligned Y-sorting so Step 03 can drop a player character directly into the world without rebuilding the map.

---

## 2. Map Dimensions

- **Grid Size:** `40 columns x 22 rows` (`0..39` horizontally, `0..21` vertically)
- **World Pixel Dimensions:** `1280 x 704` pixels
- **Project Viewport Resolution:** `1280 x 720` pixels (`canvas_items` stretch mode, `keep` aspect ratio)
- **Origin Alignment:** The root node `ForestTrainingGround` sits at `(0, 0)` so grid coordinates `(col, row)` map cleanly to world pixels `(col * 32, row * 32)`.

---

## 3. Tile Size & Rendering Configuration

- **Tile Dimensions:** `32 x 32` pixels
- **Godot TileMap Architecture:** `TileMapLayer` (native to Godot `4.7.2.stable`, replacing legacy `TileMap` multi-layer nodes)
- **Texture Filtering:** Nearest-neighbor (`textures/canvas_textures/default_texture_filter=0` in `project.godot` and `texture_filter = TEXTURE_FILTER_NEAREST` on `ForestTrainingGround`)
- **Mipmaps & Compression:** Lossless texture import (`compress/mode=0`) with mipmaps disabled (`mipmaps/generate=false`) across all pixel-art assets
- **Pixel Snapping:** `2d/snap/snap_2d_transforms_to_pixel=true` and `2d/snap/snap_2d_vertices_to_pixel=true`

---

## 4. Terrain Design

The environment uses a single organized `256 x 192` pixel tileset atlas (`8 columns x 6 rows`, 48 tiles) stored in `res://assets/environments/tilesets/forest_tileset.png` and documented in `res://assets/environments/tilesets/forest_tileset_manifest.md`.

### Planned Map Zones

| Zone | Grid Region (Approx.) | Visual & Functional Purpose |
| :--- | :--- | :--- |
| **Main Grassland** | Entire map base (`40 x 22`) | Smoothly varied meadow turf using 8 harmonious grass tiles (mid-green base, sunlit patches, shaded forest-edge grass, clover flecks, grass tufts, white/gold wildflowers, lavender blossoms, and mossy dark border turf). |
| **Central Training Clearing** | `cols 12..25, rows 6..15` (`~14 x 10` tiles) | Open rectangular-oval training ground combining packed earthy dirt transitions on the outer apron with an inner weathered stone flagstone courtyard (`cols 15..22, rows 8..13`), carved central slabs, and creeping moss. |
| **Winding Stone & Dirt Path** | `cols 16..21, rows 16..21` | Wide, curved footpath connecting the lower map entrance to the southern edge of the central clearing, accented with dirt-to-grass fringes and embedded stepping stones. A secondary stepping-stone trail (`cols 25..27, rows 8..10`) leads east toward the lotus pond. |
| **Small Lotus Pond** | `cols 28..36, rows 2..8` | Organic stepped-oval pond in the upper-right quadrant featuring deep tranquil teal water, horizontal cyan ripples, curved mossy/earthen shoreline transitions (cardinal, outer corner, and inner corner tiles), shoreline reeds, surrounding boulders, and floating lotus plants. |
| **Forest Groves** | Northern ridge, West & East borders, Southern frame | Dense framing groves of mountain pines, segmented jade bamboo clusters, smaller broad-leaf trees, boulders, and bushes arranged to frame the training ground without obstructing combat space. |

---

## 5. Object Descriptions

All 13 environment props are original, transparent-background PNG pixel-art sprites saved in `res://assets/environments/props/`:

| Asset File | Size (px) | Layer | Collision | Description |
| :--- | :--- | :--- | :--- | :--- |
| `pine_tree.png` | `96 x 112` | `SolidProps` | Trunk base (`24 x 14`) | Ancient Chinese mountain pine with tiered dark-green needle clusters, gnarled bark trunk, and contact shadow. |
| `bamboo_group.png` | `64 x 96` | `SolidProps` | Stalk base (`34 x 14`) | Five segmented jade-green bamboo culms with pale nodes and sharp lanceolate leaf canopies. |
| `small_tree.png` | `64 x 80` | `SolidProps` | Trunk base (`18 x 12`) | Rounded mountain courtyard tree with lush multi-layered green foliage crown. |
| `small_bush.png` | `32 x 32` | `SolidProps` / `PropsForeground` | Base (`20 x 11`) when solid | Compact leafy shrub with tiny golden wild berries. |
| `large_bush.png` | `48 x 40` | `SolidProps` / `PropsForeground` | Base (`32 x 14`) when solid | Wide multi-lobed forest bush accented with small lavender blossoms. |
| `small_rock.png` | `32 x 28` | `SolidProps` | Base (`22 x 11`) | Faceted weathered mountain stone with a green moss cap and side pebble. |
| `large_rock.png` | `56 x 48` | `SolidProps` | Base (`42 x 18`) | Multi-tiered mossy boulder outcrop with deep stone crevices. |
| `ancient_stone_lantern.png` | `36 x 56` | `SolidProps` | Pedestal (`18 x 11`) | Tiered Chinese stone garden lantern with curved pagoda roof eaves and warm glowing amber firebox. |
| `cultivation_stone_platform.png` | `128 x 112` | `SolidProps` | Octagonal dais polygon | Central stepped octagonal meditation altar inlaid with a carved Taiji (Yin-Yang) emblem, Bagua ring, antique gold border, and corner posts. |
| `ancient_stone_tablet.png` | `44 x 68` | `SolidProps` | Plinth (`28 x 12`) | Weathered Daoist stone stele on a stepped pedestal with arched cloud crest and etched golden runes. |
| `stone_guardian_pillar.png` | `36 x 64` | `SolidProps` | Plinth (`20 x 11`) | Carved sect courtyard boundary pillar with golden talisman band, lotus finial, and climbing moss. |
| `lotus_plant.png` | `36 x 32` | `PropsBehind` | None | Three floating notched emerald lily pads supporting a blooming pink-and-cream sacred lotus flower. |
| `small_grass_decoration.png` | `28 x 24` | `PropsBehind` / `PropsForeground` | None | Crisp swaying tuft of mountain grass with a small white-and-gold blossom. |

---

## 6. Scene Hierarchy

Scene file: `res://scenes/maps/forest_training_ground.tscn`

```text
ForestTrainingGround (Node2D)               # texture_filter = Nearest
├── GroundLayer (TileMapLayer)              # z_index = -3 | Full 40x22 base terrain
├── GroundDetailLayer (TileMapLayer)        # z_index = -2 | Transparent grass, flower, pebble, moss, bamboo leaf & reed overlays
├── WaterLayer (TileMapLayer)               # z_index = -1 | Lotus pond water & shorelines (with Physics Layer 0 collision)
├── PropsBehind (Node2D)                    # z_index = 0, y_sort_enabled = true | Lotus plants & non-blocking grass tufts
├── SolidProps (Node2D)                     # z_index = 1, y_sort_enabled = true | Trees, bamboo, rocks, bushes, lanterns, tablets, pillars & cultivation platform
├── PropsForeground (Node2D)                # z_index = 5, y_sort_enabled = true | Lower-edge foreground foliage appearing in front of future characters
└── WorldBounds (StaticBody2D)              # Invisible perimeter walls around 0..1280 x 0..704
    ├── TopBound (CollisionShape2D)
    ├── BottomBound (CollisionShape2D)
    ├── LeftBound (CollisionShape2D)
    └── RightBound (CollisionShape2D)
```

---

## 7. Collision Design

All environment colliders reside on **Physics Layer 1** (`collision_layer = 1`, `collision_mask = 0`), preparing clean static world collision for Step 03's player `CharacterBody2D`:

1. **Base-Only Solid Prop Colliders:** Every solid prop (`StaticBody2D`) under `SolidProps` places its `CollisionShape2D` tightly around its ground footprint/trunk base — never across its entire visual canopy. This lets a future player walk naturally behind pine canopies, bamboo tops, lantern eaves, and stele crests.
2. **Cultivation Stone Platform:** Uses an 8-vertex `ConvexPolygonShape2D` matched to the octagonal stepped dais footprint.
3. **Lotus Pond Water Collision:** Configured directly in `res://resources/forest_training_ground_tileset.tres` on `Physics Layer 0` for all 16 water and shoreline tiles (Rows 3–4). Full water tiles use a `32 x 32` square polygon; cardinal, outer-corner, and inner-corner shoreline tiles use tight water-zone polygons so the player can walk right up to the grassy bank without entering the water.
4. **Non-Blocking Decorations:** `GroundLayer`, `GroundDetailLayer`, `PropsBehind` (lotus plants, grass decorations), and `PropsForeground` have zero collision shapes.
5. **World Boundaries:** `WorldBounds` places four 32 px thick `RectangleShape2D` walls immediately outside the `1280 x 704` playfield edges (`TopBound`, `BottomBound`, `LeftBound`, `RightBound`).

---

## 8. Y-Sorting Strategy (Step 03 Ready)

To guarantee natural top-down depth sorting when the player character is introduced in Step 03:

- **Strict Layer Separation by `z_index`:**
  - Terrain layers (`GroundLayer = -3`, `GroundDetailLayer = -2`, `WaterLayer = -1`) always render strictly underneath all objects and future actors.
  - `PropsBehind` (`z_index = 0`) renders above water and ground (so lotus plants float on top of the pond) while remaining behind characters.
  - `SolidProps` (`z_index = 1`, `y_sort_enabled = true`) dynamically sorts every tree, bamboo cluster, rock, lantern, stele, pillar, bush, and the cultivation platform by its `Node2D.position.y`.
  - `PropsForeground` (`z_index = 5`) always renders in front of characters entering from the southern map edge.
- **Ground-Base Origin Convention:** Every `StaticBody2D` inside `SolidProps` has its local origin `(0, 0)` placed at its ground-contact line (trunk base or pedestal foot), while its child `Sprite2D` uses a negative vertical `offset.y` so the upper body/canopy rises above `y = 0`.
- **Integrating the Player in Step 03:** Add the future `Player` node as a child of `SolidProps` (with the player's node origin at their feet), or place `Player` alongside `SolidProps` inside a shared `y_sort_enabled = true` container at `z_index = 1`. Because every prop origin is already at its ground contact line, standing above a tree trunk automatically renders the player behind the canopy, and standing below renders the player in front.

---

## 9. Asset File Locations

- **Tileset Image:** `res://assets/environments/tilesets/forest_tileset.png`
- **Tileset Coordinate Manifest:** `res://assets/environments/tilesets/forest_tileset_manifest.md`
- **TileSet Resource:** `res://resources/forest_training_ground_tileset.tres`
- **Environment Props Directory:** `res://assets/environments/props/`
  - `pine_tree.png`
  - `bamboo_group.png`
  - `small_tree.png`
  - `small_bush.png`
  - `large_bush.png`
  - `small_rock.png`
  - `large_rock.png`
  - `ancient_stone_lantern.png`
  - `cultivation_stone_platform.png`
  - `ancient_stone_tablet.png`
  - `stone_guardian_pillar.png`
  - `lotus_plant.png`
  - `small_grass_decoration.png`
- **Full-Map Preview Image:** `res://assets/environments/backgrounds/forest_training_ground_preview.png`
- **Playable Map Scene:** `res://scenes/maps/forest_training_ground.tscn`
- **Documentation:** `res://docs/step02_environment_design.md`

---

## 10. How to Edit the Map in Godot

1. Open the project `D:\Cultivation_Game` in **Godot 4.7+**.
2. In the **FileSystem** dock, double-click `res://scenes/maps/forest_training_ground.tscn`.
3. **Editing Terrain (`TileMapLayer`):**
   - Select `GroundLayer`, `GroundDetailLayer`, or `WaterLayer` in the **Scene** tree.
   - Open the **TileMap** bottom panel; `forest_training_ground_tileset.tres` is already assigned.
   - Pick tiles (refer to `forest_tileset_manifest.md` for row/column meanings) and paint directly on the `40 x 22` grid.
   - Painting shoreline/water tiles on `WaterLayer` automatically includes water collision polygons.
4. **Adding or Moving Props:**
   - Move existing props directly inside `PropsBehind`, `SolidProps`, or `PropsForeground`.
   - To add a new solid prop, duplicate an existing prop `StaticBody2D` (e.g., `PineTree_01`) inside `SolidProps` so its `Sprite2D` pivot offset and base `CollisionShape2D` are preserved, then reposition it.
5. **Running the Scene:**
   - Press **F5** (Play Project) to launch `forest_training_ground.tscn` directly as the configured main scene, or **F6** (Play Current Scene).
