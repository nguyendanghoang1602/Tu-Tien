# Step 03 — Main Player Character Foundation: Unknown Cultivator

## 1. Character Concept

**Unknown Cultivator** is the playable protagonist of *Cultivation_Game* — a young male Chinese cultivation swordsman designed in detailed top-down 2D pixel art to match the Xianxia atmosphere and scale of **Thanh Van Mountain - Outer Courtyard**.

### Visual Design
- **Identity:** Young male cultivator swordsman with an agile, composed martial posture.
- **Hair:** Jet-black hair with cool dark-slate highlights, parted forehead bangs, cheek-framing side locks, and a high flowing ponytail secured by a muted antique-gold and deep-teal hair crown tie.
- **Attire:** Traditional cross-collar Chinese hanfu cultivation robe layered in dark navy blue, deep teal inner panels and wide sleeves, a crisp cream-white inner tunic/collar, a deep-teal waist sash with an ornate antique-gold clasp, subtle golden embroidered robe hems, and dark boots.
- **Weapon:** A traditional Chinese *jian* (long sword) carried diagonally across the back — golden pommel and crossguard peeking over the shoulder with a dark teal-wrapped grip and gold-tipped scabbard visible consistently across all four views.
- **Scale & Visual Fit:** Standing ~43 px tall inside a `48 x 64` px frame, harmonized directly with the `32 x 32` tile grid, `36 x 56` stone lanterns, `96 x 112` pine trees, and `128 x 112` central cultivation stone platform.

---

## 2. Sprite Sheet Specifications

- **File Path:** `res://assets/characters/player/player_idle_sheet.png`
- **Format:** RGBA PNG (transparent background, lossless import, mipmaps disabled)
- **Total Dimensions:** `192 x 256` pixels
- **Grid Layout:** `4 columns x 4 rows` (`16` frames total)
- **Frame Dimensions:** `48 x 64` pixels per frame
- **Anchor Alignment:** Boot soles are locked consistently at `y = 57` (`x = 24`) across every frame above a soft semi-transparent contact shadow, preventing horizontal or vertical drift during playback.

---

## 3. Animation Layout & SpriteFrames Resource

- **Resource Path:** `res://resources/player/player_animations.tres`
- **Playback Speed:** `4.0` FPS (looping enabled on all four animations)
- **Default / Autoplay Animation:** `idle_down`
- **Motion Style:** 4-frame subtle breathing cycle with gentle ponytail breeze sway and minor sleeve/hem movement while feet remain firmly planted on the ground.

| Row | Y Offset (px) | Animation Name | Frames | Frame Regions (`x, y, w, h`) |
| :--- | :--- | :--- | :--- | :--- |
| Row 1 (index `0`) | `0` | `idle_down` | 4 | `(0,0,48,64)`, `(48,0,48,64)`, `(96,0,48,64)`, `(144,0,48,64)` |
| Row 2 (index `1`) | `64` | `idle_up` | 4 | `(0,64,48,64)`, `(48,64,48,64)`, `(96,64,48,64)`, `(144,64,48,64)` |
| Row 3 (index `2`) | `128` | `idle_left` | 4 | `(0,128,48,64)`, `(48,128,48,64)`, `(96,128,48,64)`, `(144,128,48,64)` |
| Row 4 (index `3`) | `192` | `idle_right` | 4 | `(0,192,48,64)`, `(48,192,48,64)`, `(96,192,48,64)`, `(144,192,48,64)` |

---

## 4. Player Scene Hierarchy

Scene file: `res://scenes/player/player.tscn`

```text
Player (CharacterBody2D)                # script: res://scripts/player/player.gd
│                                       # collision_layer = 2, collision_mask = 1
│                                       # texture_filter = Nearest
├── AnimatedSprite2D                    # sprite_frames: res://resources/player/player_animations.tres
│                                       # animation = &"idle_down", autoplay = "idle_down"
│                                       # offset = Vector2(0, -25), texture_filter = Nearest
└── CollisionShape2D                    # RectangleShape2D (14 x 10 px), position = Vector2(0, -3)
```

### Script Responsibilities (`res://scripts/player/player.gd`)
- Initializes and plays the default idle animation (`idle_down`) in `_ready()`.
- Stores the current cardinal facing vector (`facing_direction: Vector2 = Vector2.DOWN`).
- Exposes `set_facing_direction(direction: Vector2) -> void` to resolve any directional vector to a cardinal direction (`DOWN`, `UP`, `LEFT`, `RIGHT`) and refresh the idle animation.
- Exposes `play_idle_animation() -> void` to play the idle animation matching `facing_direction`.
- Contains **no** movement, combat, dash, skill, HP/mana, or camera logic (deferred to later steps).

---

## 5. Collision & Y-Sorting Configuration

- **Collision Shape:** `RectangleShape2D` sized `14 x 10` pixels, offset to `Vector2(0, -3)` right around the character's boots/feet so the upper body and head can cleanly overlap canopies, lanterns, and pillars during top-down navigation.
- **Collision Layers:**
  - `collision_layer = 2` (Player layer)
  - `collision_mask = 1` (Environment solid props, pond water tiles, and world boundaries)
- **Y-Sorting Integration:**
  - `AnimatedSprite2D.offset = Vector2(0, -25)` maps texture foot pixel `y = 57` directly to the `Player` node origin `(0, 0)`.
  - `Player` is instanced inside `ForestTrainingGround/SolidProps` (`z_index = 1`, `y_sort_enabled = true`), matching the exact ground-base origin convention of all 76 environment props. Standing above a prop places the player behind it; standing below places the player in front of it. `PropsForeground` (`z_index = 5`) remains above the player.

---

## 6. Map Integration & Spawn Position

- **Integrated Map Scene:** `res://scenes/maps/forest_training_ground.tscn`
- **Node Path:** `ForestTrainingGround/SolidProps/Player`
- **Spawn Position:** `Vector2(608, 590)`
  - Adjusted slightly (`-32 px` horizontally from the suggested `640, 590`) so the cultivator stands squarely centered on the winding stone-and-dirt path between the two southern Stone Guardian Pillars (`x = 534` and `x = 714`), directly aligned below the central Taiji Cultivation Stone Platform (`x = 608`) and clear of all props and water boundaries.
- **Main Scene:** `project.godot` remains configured to launch `res://scenes/maps/forest_training_ground.tscn`.

---

## 7. Asset & File Paths

| Purpose | Resource Path |
| :--- | :--- |
| Player Idle Sprite Sheet | `res://assets/characters/player/player_idle_sheet.png` |
| Player SpriteFrames Resource | `res://resources/player/player_animations.tres` |
| Player Scene | `res://scenes/player/player.tscn` |
| Player Foundation Script | `res://scripts/player/player.gd` |
| Integrated Forest Map Scene | `res://scenes/maps/forest_training_ground.tscn` |
| Step 03 Documentation | `res://docs/step03_player_character.md` |

---

## 8. Testing & Validation Results

Validated directly against **Godot 4.7.2.stable** (`GL Compatibility` renderer):
- **Import Check (`--headless --import`):** Passed with `0` errors; `player_idle_sheet.png` imported losslessly with `mipmaps/generate=false`.
- **Resource & Scene Validation:** Verified `192 x 256` spritesheet dimensions, `4` animations (`idle_down`, `idle_up`, `idle_left`, `idle_right`) with `4` frames each at `4.0` FPS and looping enabled, `14 x 10` foot-aligned collision box, `set_facing_direction()` across all four cardinal directions, and `SolidProps/Player` integration at `(608, 590)` with `y_sort_enabled = true` (`TOTAL ERRORS=0`).
- **Live Runtime Launch & Visual Inspection:** Launched `forest_training_ground.tscn` directly in Godot 4.7.2 (`exit 0`, zero debugger/console errors) and visually verified the rendered frame: crisp nearest-neighbor pixel art, accurate scale against lanterns/pillars/trees/altar, grounded shadow on the dirt path, and clean layering.
