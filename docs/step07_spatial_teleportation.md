# Step 07 — Spatial Teleportation: Thuấn Di — Space Rift

## 1. Concept & Overview

**Thuấn Di — Space Rift** replaces a conventional physical speed dash with a Chinese Xianxia spatial teleportation technique for **Unknown Cultivator**. Rather than sliding or running across terrain, the cultivator gathers spatial energy, tears open a jagged dimensional rift in reality, dissolves into astral particles, instantly relocates to a physics-validated destination, and materializes out of a second dimensional rift with an expanding circular spatial shockwave.

All previously completed systems (Steps 01–06: 8-directional movement, 4-direction idle/walk/attack animations, smooth `Camera2D` follow, sword combat + Sword Qi, environment collisions, and Y-sorting) remain intact and integrated.

---

## 2. Controls & Direction Selection

Configured in `project.godot` under `[input]` (`deadzone = 0.2`, `device = -1`):

| InputMap Action | Default Key | Trigger Behavior |
| :--- | :--- | :--- |
| `dash` | `SPACE` (`KEY_SPACE`) | Single-press activation via `Input.is_action_just_pressed(&"dash")`; holding `SPACE` never repeats activation. |

- **With active movement input:** Teleports along `input_direction.normalized()` (full 8-directional support with normalized diagonals).
- **Without movement input:** Teleports along `facing_direction.normalized()` (last remembered cardinal facing direction).
- Direction is locked immediately on activation and updates `facing_direction` cleanly upon reappearance.

---

## 3. Configurable Teleportation Parameters (`@export_group("Spatial Teleportation")` on `Player`)

| Exported Variable | Default Value | Purpose |
| :--- | :--- | :--- |
| `teleport_distance` | `200.0` px | Maximum spatial jump distance (cardinal and normalized diagonal). |
| `teleport_activation_duration` | `0.12` s | Total brief disappearance-to-reappearance window (`0.06` s vanish -> instant relocate -> `0.06` s materialize). |
| `teleport_cooldown` | `1.2` s | Cooldown started only when teleportation succeeds. |
| `teleport_invincibility_duration` | `0.30` s | Temporary damage immunity window starting on activation. |
| `rift_lifetime` | `0.45` s | Full 8-frame animation lifetime for both origin and destination Space Rifts. |
| `space_rift_scene` | `res://scenes/effects/space_rift.tscn` | Jagged reality-tear dimensional rift VFX scene. |
| `spatial_dissolve_scene` | `res://scenes/effects/spatial_dissolve.tscn` | Character dissolve + astral particles VFX scene. |
| `spatial_reappear_scene` | `res://scenes/effects/spatial_reappear.tscn` | Materialization beams + circular shockwave VFX scene. |

---

## 4. Safe Destination Validation (Collision Architecture)

Implemented in `Player._find_safe_teleport_destination(direction: Vector2)` using Godot 4's `PhysicsDirectSpaceState2D`:

1. **Continuous Shape Sweep (`cast_motion`):** Sweeps the player's actual foot `CollisionShape2D` (`14 x 10` `RectangleShape2D`) from `global_position + body_collision.position` along `direction * teleport_distance` against `collision_mask = 1` (trees, bamboo, rocks, stone structures, cultivation platform, pond water, world boundaries) while excluding the player's own `RID`.
2. **No Obstacle Pass-Through:** Because `cast_motion` stops at the first contact fraction `safe_fraction ∈ [0.0, 1.0]`, the player can **never** jump through a tree, boulder, wall, or pond to the opposite side.
3. **Nearest Safe Reachable Position:** When an obstacle lies within `200` px, the destination backs off by `2.0` px (`OBSTACLE_BACKOFF_MARGIN`) right in front of the obstacle.
4. **Landing Clearance & World Bounds Verification (`intersect_shape`):** Confirms zero overlap at the candidate landing point and checks `_is_inside_world_bounds()` (`-320..1600` x `-288..1280`). If the reachable distance is below `MIN_TELEPORT_DISTANCE` (`16.0` px), teleportation cancels cleanly (`teleport_cancelled`) without consuming cooldown or hiding the player.

---

## 5. Visual Effects & Spritesheets

All three VFX assets are original, pixel-art-aligned transparent RGBA PNGs (lossless, mipmaps disabled, nearest-neighbor filtering) spawned into `SolidProps` for consistent Y-sorting:

| Asset / Scene | Dimensions & Grid | Description |
| :--- | :--- | :--- |
| `res://assets/effects/combat/space_rift_sheet.png`<br>`res://scenes/effects/space_rift.tscn` | `512 x 256` px<br>`4 cols x 2 rows` (`8` frames of `128 x 128` px) | Jagged reality tear: (1) small spatial distortion -> (2) thin crack -> (3) branching fractures -> (4) bright full tear -> (5) deep dark dimensional void with cyan/violet lightning, golden sparks & shards -> (6) escaping fragments -> (7) collapsing slit -> (8) vanishing wisps. Plays over `rift_lifetime` (`0.45` s) and calls `queue_free()`. |
| `res://assets/effects/combat/spatial_dissolve_sheet.png`<br>`res://scenes/effects/spatial_dissolve.tscn` | `384 x 96` px<br>`4 cols x 1 row` (`4` frames of `96 x 96` px) + `CPUParticles2D` | Preserves the exact Unknown Cultivator silhouette turning translucent sapphire/cyan/purple, contracting and fracturing into rising blue, violet, and golden particles above a shrinking spatial ring. Auto-frees on finish. |
| `res://assets/effects/combat/spatial_reappear_sheet.png`<br>`res://scenes/effects/spatial_reappear.tscn` | `384 x 96` px<br>`4 cols x 1 row` (`4` frames of `96 x 96` px) + `CPUParticles2D` | Luminous cyan-violet reconstruction flash -> vertical energy pillars + expanding double circular spatial shockwave on the ground + bursting golden/cyan particles -> fades cleanly without obscuring the player. Auto-frees on finish. |

---

## 6. Five-Phase Teleportation Sequence & Player States

Player state machine in `res://scripts/player/player.gd`: `IDLE`, `MOVING`, `ATTACKING`, `TELEPORTING` (`TELEPORTING` has highest priority).

- **Phase A — Preparation:** Lock normalized direction, validate destination safely, cancel any active attack hitbox, start cooldown (`1.2` s) and invincibility (`0.30` s), spawn Origin Space Rift, play gather/tear SFX.
- **Phase B — Disappearance:** Spawn `SpatialDissolve` at origin, play vanish SFX, hide `AnimatedSprite2D` briefly while keeping `CollisionShape2D` intact and locking movement/attacks.
- **Phase C — Instant Teleport:** At midpoint (`0.06` s), re-verify landing clearance, relocate `global_position` instantaneously (zero sliding/travel), reset `velocity = Vector2.ZERO`, spawn Destination Space Rift and `SpatialReappear`, play reappear SFX.
- **Phase D — Reappearance:** At `0.12` s, restore `AnimatedSprite2D.visible = true` and transition cleanly to `MOVING` (`walk_*`) or `IDLE` (`idle_*`).
- **Phase E — Cleanup:** Both rifts finish collapsing and call `queue_free()` (triggering optional collapse SFX on frame 6); `_exit_tree()` safety guard guarantees the player is never left invisible.

---

## 7. Invincibility, Cooldown & Sound Architecture

- **Temporary Invincibility (`0.30` s):** Integrated directly with `Player.take_damage(amount: int, source: Node = null) -> bool`. Incoming damage returns `false` and emits `damage_ignored_invincible` while `_invincibility_timer > 0.0`, then automatically resumes normal damage acceptance (`damage_received`) after `0.30` s. Environmental collisions remain active at all times.
- **Cooldown (`1.2` s):** Starts only on validated teleportation; cancelled blocked teleports do not trigger cooldown.
- **Sound Effect Architecture (`Player/SpatialSfx`):** Five dedicated `AudioStreamPlayer` nodes wired to original procedural `.wav` assets in `res://assets/audio/sfx/`:
  - `SfxGather` -> `spatial_gather.wav`
  - `SfxTear` -> `space_tear.wav`
  - `SfxVanish` -> `teleport_vanish.wav`
  - `SfxReappear` -> `teleport_reappear.wav`
  - `SfxCollapse` -> `rift_collapse.wav`

---

## 8. Camera Integration

The existing Step 05 `Camera2D` (`position_smoothing_enabled = true`, `position_smoothing_speed = 6.0`, `limit_smoothed = true`, limits `(-320, -288, 1600, 1280)`) is preserved unchanged. Because `reset_smoothing()` is **not** called on teleport, the camera glides smoothly to the new destination while strictly honoring all four world boundaries and keeping pixel art sharp.

---

## 9. Testing Results (Godot 4.7.2.stable)

All 18 required tests were executed directly in **Godot 4.7.2.stable** inside `forest_training_ground.tscn` (`FAILURES=0`, `0` runtime errors):

| # | Test Scenario | Result | Verification Details |
| :--- | :--- | :--- | :--- |
| 1 | Space facing Up | **PASS** | `(608, 720) -> (608, 520)`, `dy = -200.0` |
| 2 | Space facing Down | **PASS** | `(608, 560) -> (608, 760)`, `dy = +200.0` |
| 3 | Space facing Left | **PASS** | `(660, 440) -> (460, 440)`, `dx = -200.0` |
| 4 | Space facing Right | **PASS** | `(460, 440) -> (660, 440)`, `dx = +200.0` |
| 5 | Space without movement input | **PASS** | Teleported `200.00` px along last facing direction (`UP`) |
| 6 | Diagonal teleportation (`S + D`) | **PASS** | Normalized diagonal displacement `(142.2, 142.2)` |
| 7 | Teleportation distance | **PASS** | Measured `200.00` px exact on clear path |
| 8 | Teleport into Pine Tree | **PASS** | Stopped cleanly at `(368.0, 659.25)` before trunk `(368, 646)`; zero pass-through |
| 9 | Teleport into Large Rock | **PASS** | Stopped cleanly at `(376.0, 535.69)` before boulder `(376, 524)`; zero pass-through |
| 10 | Teleport at map boundary | **PASS** | Clamped cleanly at `y = 1271.19` inside `bottom_bound = 1280` |
| 11 | Disappearance animation | **PASS** | `SpatialDissolve` spawned, sprite hid briefly, restored cleanly |
| 12 | Space Rift animation | **PASS** | Both origin & destination rifts (`2`) spawned and auto-freed cleanly |
| 13 | Reappearance animation | **PASS** | `SpatialReappear` spawned and player restored visible |
| 14 | Invincibility (`0.30` s) | **PASS** | `take_damage` ignored during window (`false`), accepted after (`true`) |
| 15 | Cooldown (`1.2` s) | **PASS** | Repeated Space presses blocked (`starts = 1`, `cd_rem = 0.67 s`) |
| 16 | Camera smooth follow | **PASS** | Camera smoothly tracked upward (`cam_dy = -370.6`, inside world limits) |
| 17 | Interaction with sword attacks | **PASS** | Sword attack (`J`) triggered `attack_right` cleanly right after teleport |
| 18 | Restart project | **PASS** | Two consecutive cold launches exited cleanly (`exit 0`, zero errors) |

---

## 10. Known Limitations

- **None** within Step 07 scope.
- Cooldown HUD indicator, enemy projectiles testing invincibility in live combat, and additional cultivation movement arts belong to future roadmap steps.
