# Step 08 — Player Health, Damage, Healing and Death System

## 1. Overview

Step 08 implements a complete, reusable player health, damage, healing, unified invincibility, optional HP regeneration, death state, and screen-space HP bar UI system for **Unknown Cultivator**, fully integrated with all Step 01–07 systems (8-directional movement, smooth `Camera2D`, directional sword combat + Sword Qi, and **Thuấn Di — Space Rift** spatial teleportation).

---

## 2. Health Configuration (`@export_group("Health")` on `Player`)

| Exported Variable | Default Value | Constraints & Behavior |
| :--- | :--- | :--- |
| `max_hp` | `1000` | Minimum `1`. Updating `max_hp` clamps `current_hp` and emits `health_changed`. |
| `current_hp` | `1000` | Initialized to `max_hp` in `_ready()`. Always clamped to `[0, max_hp]`. |
| `damage_invincibility_duration` | `0.80` s | Post-hit damage immunity window. |
| `hurt_flash_duration` | `0.14` s | Non-permanent red sprite flash duration on damage. |
| `hurt_animation_duration` | `0.22` s | Short hit-reaction animation duration. |
| `hp_regeneration_enabled` | `false` | Optional passive HP regeneration (disabled by default). |
| `hp_regeneration_per_second` | `10.0` hp/s | Fractional accumulator adds whole HP smoothly when enabled and alive. |
| `hit_impact_scene` | `res://scenes/effects/hit_impact_effect.tscn` | Crimson-red pixel burst + impact particles VFX. |
| `heal_effect_scene` | `res://scenes/effects/heal_effect.tscn` | Green & golden spiraling cultivation healing energy VFX. |

---

## 3. Damage & Healing Interfaces

### Damage Interface (`take_damage(amount: int, source: Node = null) -> bool`)
- Validates `amount > 0` and ignores calls when `is_dead` is `true`.
- Ignores incoming damage when `is_invincible()` is `true` (emits `damage_ignored_invincible` and returns `false`).
- Reduces `current_hp` clamped to `>= 0`, emits `health_changed` and `damaged(amount, current_hp, source)`.
- Spawns `hit_impact_effect.tscn`, applies a non-permanent red sprite flash (restoring `Color.WHITE` cleanly without altering sprite materials), plays the 3-frame `hurt` animation, and activates `&"damage"` invincibility (`0.80` s).
- When `current_hp` reaches `0`, transitions immediately to `PlayerState.DEAD` via `_trigger_death()`.

### Healing Interface (`heal(amount: int) -> int`)
- Validates `amount > 0` and refuses healing when `is_dead` is `true` (returns `0`).
- Clamps `current_hp` to `<= max_hp`, emits `health_changed` and `healed(restored, current_hp)`.
- Spawns `heal_effect.tscn` (spiraling emerald-green & golden cultivation energy + rising particles) and plays a subtle green-gold flash when HP increases.

### Dynamic Max HP (`set_max_hp(new_max_hp: int, restore_ratio: bool = false) -> void`)
- Safely updates `max_hp` (optionally preserving HP percentage) and immediately notifies the HP UI via `health_changed`.

---

## 4. Unified Invincibility Architecture

Implemented via a source-keyed timer dictionary in `res://scripts/player/player.gd`:

```gdscript
var _invincibility_sources: Dictionary = {}
```

- `grant_invincibility(source: StringName, duration: float)` tracks independent immunity timers such as `&"damage"` (`0.80` s) and `&"teleport"` (`0.30` s).
- Each source counts down independently in `_update_timers(delta)`.
- `is_invincible()` returns `true` while **any** source remains active.
- **Zero Conflicts:** Activating **Space Rift** while already under damage-recovery invincibility never shortens or overwrites the `0.80` s damage immunity; taking damage is blocked during teleportation without interrupting the rift sequence; environmental collision (`collision_mask = 1`) is never disabled.
- Visual feedback: subtle alpha flicker while `&"damage"` invincibility is active (restoring `Color.WHITE` cleanly on expiry).

---

## 5. Death State & Animations

- **Spritesheet:** `res://assets/characters/player/player_hurt_death_sheet.png` (`288 x 128` px = `6 cols x 2 rows` of `48 x 64` px frames), integrated into `res://resources/player/player_animations.tres` (`14` animations total):
  - `hurt`: Row 1 (`3` frames, `12.0` FPS, non-looping)
  - `death`: Row 2 (`6` frames, `8.0` FPS, non-looping — stagger -> drop to knees -> sideways collapse -> fallen resting posture with fading cyan & gold spiritual energy)
- **Death Behavior (`PlayerState.DEAD`):**
  - Disables movement, attacks, teleportation, healing, HP regeneration, and further damage.
  - Safely disables `AttackArea` hitbox, clears invincibility, keeps `AnimatedSprite2D.visible = true` and `modulate = Color.WHITE`, plays `death` once, keeps the `Player` node in the scene tree (no deletion or auto-restart), and emits `died`.
  - Exposes a clean future-ready `respawn(spawn_position: Vector2 = global_position) -> void` method (not triggered automatically).

---

## 6. Screen-Space HP Bar UI & Signal Architecture

- **Scene & Script:** `res://scenes/UI/player_health_bar.tscn` + `res://scripts/UI/player_health_bar.gd` (reusing the project's existing `scenes/UI/` and `scripts/UI/` directories).
- **Layout:** `CanvasLayer` (`layer = 10`) pinned top-left at `(20, 20)` so it stays rock-steady during camera movement:
  - Dark obsidian-slate frame with `2` px antique muted-gold border.
  - Crimson-red `ProgressBar` fill with smooth `0.22` s quadratic ease-out tween.
  - Crisp immediate text display (`HP 1000 / 1000`), automatically handling `max_hp` changes.
  - Centered `"YOU HAVE FALLEN"` death notification banner revealed automatically on `player.died`.
- **Signals on `Player`:**
  - `health_changed(current: int, maximum: int)`
  - `damaged(amount: int, current: int, source: Node)`
  - `healed(amount: int, current: int)`
  - `died()`

---

## 7. Automated Godot 4.7 Test Results

All 15 required tests were executed directly in **Godot 4.7.2.stable** inside `forest_training_ground.tscn` (`FAILURES=0`, `0` runtime errors):

| Test | Scenario | Result | Verification Details |
| :--- | :--- | :--- | :--- |
| **TEST 1** | Start game | **PASS** | `1000 / 1000`, label `'HP 1000 / 1000'` |
| **TEST 2** | Apply `100` damage | **PASS** | `900 / 1000`, `anim = hurt`, label updated |
| **TEST 3** | Apply `200` damage | **PASS** | `700 / 1000`, label `'HP 700 / 1000'` |
| **TEST 4** | Heal `200` HP | **PASS** | `900 / 1000`, green-gold healing VFX verified |
| **TEST 5** | Heal above max HP | **PASS** | Capped cleanly at `1000 / 1000` (`healed = 100`) |
| **TEST 6** | Apply repeated damage | **PASS** | Blocked during `0.80` s damage invincibility (`hp = 900`) |
| **TEST 7** | Teleport while invincible | **PASS** | Unified `&"damage"` + `&"teleport"` immunity active simultaneously; HP preserved (`900`) |
| **TEST 8** | Damage after invincibility ends | **PASS** | Invincibility expired cleanly; next hit applied normally |
| **TEST 9** | Reduce HP to `0` | **PASS** | Entered `DEAD`, `anim = death`, `died` signal & death banner displayed |
| **TEST 10** | Move after death | **PASS** | Blocked (`dist = 0.00`, `vel = (0, 0)`) |
| **TEST 11** | Attack after death | **PASS** | Blocked (`is_attacking = false`) |
| **TEST 12** | Teleport after death | **PASS** | Blocked (`is_teleporting = false`) |
| **TEST 13** | Heal after death | **PASS** | Blocked (`heal_ret = 0`, `hp = 0`) |
| **TEST 14** | HP Bar UI & text | **PASS** | Smooth fill tween reached `1000.0` alive and `0.0` dead; text & death banner accurate |
| **TEST 15** | Restart game | **PASS** | Two cold launches exited cleanly (`R1_EXIT:0`, `R2_EXIT:0`) with full `1000 / 1000` HP |

---

## 8. Known Limitations

- **None** within Step 08 scope.
- Note on UI directory casing: the existing Step 01 directories are `scenes/UI/` and `scripts/UI/` (uppercase `UI`), so `player_health_bar.tscn` and `player_health_bar.gd` are stored inside those exact directories to match Godot's case-sensitive `res://` paths cleanly.
- Enemy AI damage sources, healing potions/inventory, respawn flow UI, and full HUD elements belong to future steps.
