# Step 05 — Camera Follow System & World Expansion

## 1. Camera Architecture

Step 05 introduces a smooth, pixel-art-friendly `Camera2D` follow system attached directly to the **Unknown Cultivator** (`res://scenes/player/player.tscn`) and expands **Thanh Van Mountain - Outer Courtyard** (`res://scenes/maps/forest_training_ground.tscn`) so the camera has natural room to travel in all four directions while keeping every Step 02–04 asset and system intact.

- **Single Active Camera:** One `Camera2D` child node on `Player` becomes active immediately on startup (`enabled = true`, `make_current()`). No duplicate or secondary cameras exist.
- **Dynamic World-Bound Sync:** A lightweight map initializer (`res://scripts/maps/forest_training_ground.gd`) computes the exact world pixel bounds directly from `GroundLayer.get_used_rect() * tile_set.tile_size` and applies them via `Player.configure_camera_limits(world_rect)` on `_ready()`.

---

## 2. Camera Node Placement

Scene hierarchy of `res://scenes/player/player.tscn`:

```text
Player (CharacterBody2D)            # script: res://scripts/player/player.gd
├── AnimatedSprite2D                # 4-direction idle & walk animations (offset = (0, -25))
├── CollisionShape2D                # Foot collider (RectangleShape2D 14 x 10 at (0, -3))
└── Camera2D                        # Smooth physics-synced player-follow camera
```

---

## 3. Camera Smoothing & Configuration

Configured both on the `Camera2D` node in `player.tscn` and initialized cleanly in `player.gd`:

| Property | Value | Reason |
| :--- | :--- | :--- |
| `enabled` | `true` | Active automatically when the map launches. |
| `zoom` | `Vector2(1.0, 1.0)` | Preserves native `1:1` pixel-art scale inside the `1280 x 720` viewport. |
| `ignore_rotation` | `true` | Camera never rotates with the character. |
| `process_callback` | `CAMERA2D_PROCESS_PHYSICS` (`0`) | Synchronizes camera tracking with `CharacterBody2D._physics_process()`, eliminating 1-frame physics/idle jitter. |
| `position_smoothing_enabled` | `true` | Smooth, responsive follow without abrupt starts or stops. |
| `position_smoothing_speed` | `6.0` (exported as `camera_smoothing_speed` on `Player`) | Responsive top-down action RPG tracking that settles cleanly when the player stops. |
| `limit_smoothed` | `true` | Smoothly eases into map boundaries without harsh clipping snaps. |

---

## 4. Expanded Map Dimensions & World Boundaries

To provide meaningful camera travel beyond the `1280 x 720` viewport without shifting or altering any existing Step 02–04 coordinates, `GroundLayer` and `GroundDetailLayer` were extended outward using Godot 4 `TileMapLayer` negative and positive cell coordinates around the preserved `(0..39, 0..21)` core courtyard:

| Metric | Original (Step 02) | Expanded (Step 05) |
| :--- | :--- | :--- |
| **Tile Column Range** | `0 .. 39` (`40` cols) | `-10 .. 49` (`60` cols) |
| **Tile Row Range** | `0 .. 21` (`22` rows) | `-9 .. 39` (`49` rows) |
| **Total Ground Cells** | `880` tiles | `2,940` tiles |
| **World Pixel Bounds** | `0..1280` x `0..704` | `-320..1600` x `-288..1280` |
| **Total World Size** | `1280 x 704` px | `1920 x 1568` px |

### Camera Limits & `WorldBounds` Collision Alignment

- **Camera Limits:**
  - `limit_left = -320`
  - `limit_top = -288`
  - `limit_right = 1600`
  - `limit_bottom = 1280`
- **Clamped Screen Center Range (at `1280 x 720` viewport):**
  - Horizontal center range: `320 .. 960` (`640` px of smooth horizontal scroll)
  - Vertical center range: `72 .. 920` (`848` px of smooth vertical scroll)
- **Updated `WorldBounds` (`StaticBody2D`, 4 non-duplicated `CollisionShape2D` walls):**
  - `TopBound`: `position = (640, -304)`, `size = (1984, 32)`
  - `BottomBound`: `position = (640, 1296)`, `size = (1984, 32)`
  - `LeftBound`: `position = (-336, 496)`, `size = (32, 1632)`
  - `RightBound`: `position = (1616, 496)`, `size = (32, 1632)`

### Environment Preservation
- All original Step 02 content — including the octagonal Taiji Cultivation Stone Platform at `(608, 344)`, the upper-right Lotus Pond (`57` water/shoreline tiles with collision), lanterns, steles, guardian pillars, pine trees, bamboo groves, boulders, and the player spawn at `(608, 590)` — remains intact at its exact original coordinates.
- The southern dirt-and-stone entrance path continues naturally southward (`rows 22..39`) through new outer pine and bamboo groves, trail lanterns, a Daoist trail stele, and lower guardian pillars.
- `PropsForeground` lower-border foliage was shifted cleanly to the new southern edge (`y = 1272..1274`) so it remains true foreground border framing.

---

## 5. Camera Initialization

1. `Player._ready()` configures `Camera2D`, calls `camera.make_current()`, and invokes `camera.reset_smoothing()`.
2. `ForestTrainingGround._ready()` computes exact world pixel bounds from `GroundLayer` and calls `Player.configure_camera_limits(world_rect)`, which applies the 4 limits and calls `camera.reset_smoothing()`.
3. On frame 1 at spawn `(608, 590)`, `camera.get_screen_center_position()` equals `(608.0, 590.0)` (`distance = 0.00 px`) — zero sweep from `(0, 0)` and zero initialization jump.

---

## 6. Pixel-Art Rendering Considerations

- `project.godot` keeps `default_texture_filter = 0` (Nearest), `viewport = 1280 x 720`, `stretch/mode = "canvas_items"`, `stretch/aspect = "keep"`, `2d/snap/snap_2d_transforms_to_pixel = true`, and `2d/snap/snap_2d_vertices_to_pixel = true`.
- Combining `CAMERA2D_PROCESS_PHYSICS` with `zoom = Vector2(1.0, 1.0)` and pixel-snapped transforms prevents both sub-pixel texture blurring and physics-vs-render frame jitter during cardinal and diagonal motion.

---

## 7. Testing Results (Godot 4.7.2.stable)

All 12 required tests were executed directly in **Godot 4.7.2.stable** with `0` failures and `0` runtime/console errors:

| Test | Verification | Result |
| :--- | :--- | :--- |
| **TEST 1 — Initialization** | Frame-1 screen center `(608.0, 590.0)` matches player `(608.0, 590.0)` (`dist = 0.00`), limits `(-320, -288, 1600, 1280)`. | **PASS** |
| **TEST 2 — Move Up (`W`)** | Smooth upward camera tracking (`cam_dy = -38.0`), `walk_up`. | **PASS** |
| **TEST 3 — Move Down (`S`)** | Smooth downward camera tracking (`cam_dy = +38.0`), `walk_down`. | **PASS** |
| **TEST 4 — Move Left (`A`)** | Smooth leftward camera tracking (`cam_dx = -38.0`), `walk_left`. | **PASS** |
| **TEST 5 — Move Right (`D`)** | Smooth rightward camera tracking (`cam_dx = +38.0`), `walk_right`. | **PASS** |
| **TEST 6 — Diagonal Movement** | Smooth monotonic diagonal tracking (`cam_delta = (+26.9, -26.9)`, `jitter = false`). | **PASS** |
| **TEST 7 — Stop Moving** | Player stops (`vel = (0, 0)`), switches to `idle_*`, camera settles cleanly (`settle_dist = 0.30 px`). | **PASS** |
| **TEST 8 — Map Edge Clamping** | NW center clamped to `(320.0, 72.0)`, SE center clamped to `(960.0, 920.0)`; all edge pixels filled with terrain (zero empty/black borders). | **PASS** |
| **TEST 9 — Environment Preservation** | Training altar `(608, 344)`, pond (`57` cells), trees, bamboo, lanterns, and path preserved intact; expanded `GroundLayer` `(-10, -9, 60, 49)`. | **PASS** |
| **TEST 10 — Player System** | All 8 animations (`4` idle + `4` walk) and `180.0 px/s` movement intact. | **PASS** |
| **TEST 11 — Collision** | Expanded `WorldBounds` south wall and existing Lotus Pond water collisions both block the player cleanly. | **PASS** |
| **TEST 12 — Restart** | Two consecutive cold project launches exited cleanly (`exit 0`, zero errors) with deterministic camera initialization. | **PASS** |

---

## 8. Known Limitations

- **None** within Step 05 scope.
- Advanced camera features (combat screen shake, look-ahead, dynamic zoom, minimap) are intentionally excluded and reserved for later steps.
