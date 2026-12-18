# Cultivation_Game — Complete Long-Term Weapon & Artifact System Architecture

## 1. System Overview

The **Complete Long-Term Cultivation Weapon & Artifact System** builds a modular, data-driven RPG combat and equipment ecosystem directly on top of Steps 01–08 of **Cultivation_Game** (`Godot 4.7.2.stable`, `1280 x 720`, nearest-neighbor pixel art).

All core gameplay definitions (weapons, artifacts, rarities, elements, evolution chains, weapon spirits, weapon skill trees, cultivation synergies, and combination techniques) live in typed Godot `Resource` `.tres` files under `res://resources/`, indexed by `EquipmentDatabase` and driven at runtime by decoupled subsystems attached to `Player`:

- `SpiritualEnergy` (`SpiritualEnergySystem`) — Independent spiritual Qi pool & regeneration.
- `EquipmentManager` — 8-slot equipment architecture, validation, comparison, progression, and serialization.
- `WeaponController` — Distinct combat execution, combos, active skills, SFX, and VFX for all 8 weapon categories.
- `ArtifactController` — Floating/orbiting artifact visuals, active barriers/beams/summons, cooldowns, and energy management for all 8 artifact categories.
- `CombinationController` — Execution engine for all 5 Weapon + Artifact Combination Techniques.

All existing Step 01–08 systems (8-directional movement, `Camera2D`, Sword Qi, `Thuấn Di — Space Rift` teleportation, `1000` Base HP/Damage/Healing/Unified Invincibility/Death) remain fully intact and integrated.

---

## 2. Eight Primary Weapon Categories

Each weapon category is defined by a `WeaponData` `.tres` resource in `res://resources/weapons/` with distinct `AttackPattern`, cooldown, reach, hitbox geometry, combo count, movement-lock rule, special abilities, pixel-art icon (`32x32`), spritesheet (`240x128`), and synthesized `.wav` SFX:

| # | Category | Vietnamese | Starter Resource | Attack Pattern | Element | CD / Reach / Combo | Special Abilities |
|---|---|---|---|---|---|---|---|
| 1 | **Sword** | Kiếm | `weapon_sword.tres` | `MELEE_COMBO` (fast slashes + Sword Qi finisher) | Spirit | `0.42s` / `38px` / 3-hit | Sword Wave, Sword Rain, Sword Storm |
| 2 | **Saber** | Đao | `weapon_saber.tres` | `HEAVY_ARC` (wide cleave + blazing arc wave + high knockback) | Fire | `0.64s` / `44px` / 2-hit | Crescent Slash, Earth Cleaver, Golden Saber Storm |
| 3 | **Spear** | Thương | `weapon_spear.tres` | `PIERCING_THRUST` (long narrow piercing thrust + lightning lance) | Lightning | `0.48s` / `66px` / 3-hit | Dragon Thrust, Piercing Dragon, Spear Rain |
| 4 | **Halberd** | Kích | `weapon_halberd.tres` | `SWEEP_THRUST` (alternating wide sweep & long thrust + quake) | Earth | `0.56s` / `54px` / 3-hit | Heaven Splitter, Crescent Sweep, Heavenly Halberd Formation |
| 5 | **Fist / Gauntlets** | Đấm Tay | `weapon_fist.tres` | `RAPID_PUNCH` (ultra-fast mobile 4-hit + golden qi shockwave) | Earth | `0.28s` / `28px` / 4-hit | Dragon Fist, Mountain Breaking Punch, Thousand Fist Storm |
| 6 | **Folding Fan** | Quạt | `weapon_fan.tres` | `WIND_PROJECTILE` (mobile attack firing wind blades + cyclone) | Wind | `0.40s` / `42px` / 3-hit | Wind Blade, Thousand Leaf Storm, Heavenly Tornado |
| 7 | **Staff** | Trượng | `weapon_staff.tres` | `SPIRIT_CAST` (ranged luminous orbs + astral beam & nova) | Light | `0.52s` / `46px` / 3-hit | Spiritual Beam, Elemental Nova, Heavenly Barrier |
| 8 | **Sickle** | Liềm | `weapon_sickle.tres` | `RETURNING_SICKLE` (curved slash + spinning returning boomerang) | Dark | `0.46s` / `42px` / 3-hit | Soul Crescent, Reaping Storm, Phantom Sickle |

---

## 3. Eight Artifact Categories & Single-Active Combat Rules

Artifacts (`ArtifactData` in `res://resources/artifacts/`) are strictly decoupled from permanent passive orbiting clutter. **No artifacts permanently orbit the player character.** Instead, the combat system enforces:

- **1 Main Weapon + 1 Selected Active Artifact:** Only one artifact can be selected and active at any given time; switching selection immediately swaps passive bonuses and cancels any active barrier or summon from the previous artifact.
- **Five-Slot Square Artifact Quick Bar:** Bottom-center HUD displays 5 quick-access square slots (`1`–`5`, mouse-clickable + keys `1`–`5`, or `[E]` to trigger the currently selected artifact):
  - Slot 1: `JADE_PENDANT` (Azure Jade Pendant) — temporary emerald spiritual seal (`4.5s`, 40% DR + 45 HP heal)
  - Slot 2: `MYSTICAL_MIRROR` (Heavenly Spirit Mirror) — temporary reflective mirror barrier in front of player (`3.0s`, 25% DR) + piercing light beam
  - Slot 3: `FLYING_SWORDS` (Nine-Cloud Flying Swords) — temporary controlled attack volley of 3 homing flying swords (`1.65s` lifetime, vanish cleanly)
  - Slot 4: `MAGICAL_PAGODA` (Golden Suppression Pagoda) — temporary golden pagoda hovering above pulsing suppression field (`3.2s`)
  - Slot 5: `MAGICAL_WHEEL` (Celestial Dharma Wheel) — temporary rotating wheel core + 4 short-lived wheel blades (`2.6s`)
- Remaining owned artifacts (`SPIRITUAL_GOURD`, `TALISMANS`, `SPIRITUAL_BELL`) can be assigned into any quick slot via the Equipment UI and cast temporary controlled summon animations + projectiles cleanly.

| # | Category | Vietnamese | Active Behavior | Qi / CD | Passive & Temporary Active Function |
|---|---|---|---|---|---|
| 1 | **Jade Pendant** | Ngọc Bội | `PROTECTIVE_BARRIER` | `35 Qi` / `7.0s` | +HP/Def/Regen/Res; erects temporary 40% DR seal + restores 45 HP |
| 2 | **Mystical Mirror** | Bảo Kính | `MIRROR_LIGHT_BEAM` | `40 Qi` / `6.5s` | +Magic/Def/Res; temporary 25% reflective barrier + piercing light beam |
| 3 | **Flying Swords** | Phi Kiếm | `TRACKING_SWORDS` | `35 Qi` / `5.0s` | +Phys/AtkSpd/Crit; temporary controlled volley of 3 homing flying swords |
| 4 | **Magical Pagoda** | Bảo Tháp | `SUPPRESSION_FIELD` | `45 Qi` / `8.0s` | +Def/MaxQi/HP; temporary golden pagoda over pulsing area suppression field |
| 5 | **Spiritual Gourd** | Hồ Lô | `SPIRIT_RELEASE_VOLLEY` | `25 Qi` / `6.0s` | +MaxQi/Magic/CDR; temporary gourd release + 3 spirit bolts + restores 20 Qi |
| 6 | **Talismans** | Phù Lục | `TALISMAN_SEAL_BLAST` | `38 Qi` / `5.5s` | +Magic/ElemDmg/SkillEff; temporary detonating elemental talisman seal |
| 7 | **Spiritual Bell** | Pháp Chuông | `RESONANT_SHOCKWAVE` | `40 Qi` / `7.0s` | +Def/HP/CDR/Res; temporary overhead bell + golden shockwave ring + 20% DR |
| 8 | **Magical Wheel** | Pháp Luân | `ORBITING_WHEEL_BLADES` | `42 Qi` / `6.0s` | +Phys/Magic/Crit/Speed/Range; temporary spinning wheel + 4 short-lived blades |

---

## 4. Equipment Slot Architecture

Managed by `EquipmentManager` (`res://scripts/equipment/equipment_manager.gd`):

1. `MAIN_WEAPON` — Active primary weapon used for basic attacks (`J`/LMB), weapon skills (`K`), and combinations (`R`).
2. `SECONDARY_WEAPON` — Reserve weapon swappable via `Q` (`switch_weapon`).
3. `ARTIFACT_1` .. `ARTIFACT_5` — Five quick-bar artifact slots (`1`–`5`, configurable unlock count `unlocked_artifact_slots: 1..5`). Only the currently selected slot (`selected_artifact_slot_index`) is active in combat at any time.
4. `SPIRITUAL_ACCESSORY` — Future accessory slot.
5. `SPECIAL_ARTIFACT` — Dedicated slot for special/unique artifacts (`allowed_special_slot_only`).

Validation rules enforce slot type compatibility, realm requirements, duplicate weapon prevention, duplicate artifact instance/category prevention, locked-slot enforcement, and combat-lock guards during active attack/teleport animations.

---

## 5. Rarity System (6 Active + 7th Configurable Tier)

Defined in `res://resources/rarities/` via `RarityData`:

| Tier | Name | Vietnamese | Multiplier | Max Level | Max Refine | Spirit Eligible | Active |
|---|---|---|---|---|---|---|---|
| 0 | Common | Phàm Phẩm | `1.00x` | 20 | +5 | No | Yes |
| 1 | Spirit | Linh Phẩm | `1.22x` | 30 | +7 | No | Yes |
| 2 | Mystic | Huyền Phẩm | `1.48x` | 40 | +9 | Yes | Yes |
| 3 | Earth | Địa Phẩm | `1.80x` | 50 | +11 | Yes | Yes |
| 4 | Heaven | Thiên Phẩm | `2.20x` | 60 | +13 | Yes | Yes |
| 5 | Immortal | Tiên Phẩm | `2.75x` | 80 | +15 | Yes | Yes |
| 6 | **Divine** | **Thần Phẩm** | `3.50x` | 100 | +20 | Yes | Configurable (`false`) |

---

## 6. Weapon & Artifact Leveling and Safe Refinement

Handled by `WeaponEnhancementSystem` (`res://scripts/progression/weapon_enhancement_system.gd`):

- **Leveling:** Deterministic non-grind material cost curve `(25 + level * 12) * (1 + tier * 0.25)`, capped at `RarityData.max_level`. Milestones at **Lv.10** (`+8%` skill effectiveness), **Lv.20** (`+4%` crit chance), **Lv.30** (`+12%` elemental damage), and **Lv.40** (`+20%` crit damage + awakening eligibility).
- **Safe Refinement:** Deterministic material cost and decreasing success probability (clamped to `[35%, 100%]`). Refinement failure **never destroys equipment and never reduces refinement level** — zero predatory or gambling penalties.

---

## 7. Evolution and Awakening

Sixteen data-driven `EvolutionData` `.tres` chains in `res://resources/weapon_evolution/` cover all 8 weapon categories (5 stages each, e.g. *Ordinary Sword → Spirit Sword → Mystic Sword → Heavenly Sword → Immortal Sword*) and all 8 artifact categories (3 stages each).

- **Evolution Gates:** Checks weapon/artifact level, refinement level, `cultivation_realm` interface, material cost, and optional `completed_quest_flags` interface.
- **Awakening (`Thức Tỉnh`):** Unlocks a unique awakening skill name, awakening aura color, `+30%` base stat multiplier, `+6%` crit chance, and `+15%` skill effectiveness.

---

## 8. Weapon & Artifact Spirits (Khí Linh)

Ten `WeaponSpiritData` resources in `res://resources/weapon_spirits/` (8 weapon spirits + 2 artifact spirits) attach to Mystic-tier (`Huyền Phẩm`) or higher items:

- Tracks `spirit_id`, `spirit_level`, `spirit_bond` (`0..100`), and `spirit_awakened` (auto-awakens at `bond >= 80`).
- Provides scaling passive stat bonuses (`+35%` stronger when spirit is awakened) and future dialogue/interaction interfaces (`can_interact()`, `get_spirit_greeting()`).

---

## 9. Elemental System (10 Elements)

Defined in `res://resources/elements/` via `ElementData`:

1. **Fire (Hỏa)** — `BURN_DOT` (strong vs Ice, weak vs Water)
2. **Ice (Băng)** — `CHILL_SLOW` (strong vs Wind, weak vs Fire)
3. **Lightning (Lôi)** — `CHAIN_BURST` (strong vs Water, weak vs Earth)
4. **Wind (Phong)** — `WIND_KNOCKBACK` (strong vs Earth, weak vs Ice)
5. **Earth (Thổ)** — `EARTH_STAGGER` (strong vs Lightning, weak vs Wind)
6. **Water (Thủy)** — `WATER_CONTROL` (strong vs Fire, weak vs Lightning)
7. **Light (Quang)** — `LIGHT_PURIFY` (strong vs Dark)
8. **Dark (Ám)** — `DARK_CURSE` (strong vs Light)
9. **Spirit (Linh Lực)** — `SPIRIT_AMP` (neutral universal qi)
10. **Space (Không Gian)** — `SPACE_DISTORT` (neutral dimensional law)

`get_interaction_multiplier(target_element)` returns `1.25x` on advantage, `0.85x` on disadvantage, and `1.0x` on neutral matchups.

---

## 10. Modular Weapon Skill Trees (96 Skills Total)

Eight `WeaponSkillTree` `.tres` files in `res://resources/weapon_skills/` provide **12 modular skills per primary weapon category (96 skills total)**:

- **3 Basic Upgrades** (`req Lv 1, 5, 10`)
- **3 Active Skills** (`req Lv 1, 10, 18`)
- **3 Passive Skills** (`req Lv 5, 15, 25`)
- **2 Advanced Skills** (`req Lv 20, 30`)
- **1 Ultimate Skill** (`req Lv 35`)

`WeaponSkillTree` enforces prerequisite chains, level/awakening gates, max ranks, active skill selection (`K`), and automatic passive bonus aggregation.

---

## 11. Cultivation Synergies

Six data-driven `CultivationSynergyData` resources in `res://resources/synergies/` connect `cultivation_path`, weapon categories, artifact categories, elements, and awakened spirits (e.g., *Sword Cultivation Resonance*, *Body Tempering Might*, *Elemental Dao Mastery*, *Flying Sword Harmony*, *Jade Spiritual Sanctuary*, *Awakened Spirit Unison*).

---

## 12. Weapon + Artifact Combination Techniques

Five `CombinationData` resources in `res://resources/synergies/` execute via `CombinationController` (`R`):

1. **Sword + Flying Swords → Heavenly Sword Formation (*Thiên Kiếm Trận*)**
2. **Folding Fan + Magical Pagoda → Infinite Wind Domain (*Vô Cực Phong Vực*)**
3. **Staff + Talismans → Elemental Catastrophe (*Ngũ Hành Thiên Kiếp*)**
4. **Spear + Magical Wheel → Piercing Wheel Formation (*Phá Thiên Luân Trận*)**
5. **Fist + Spiritual Bell → Heaven-Shaking Fist (*Chấn Thiên Quyền Ấn*)**

---

## 13. Centralized Stat Calculation Architecture

`EquipmentStatCalculator` (`res://scripts/equipment/equipment_stat_calculator.gd`) aggregates all **15 attributes** (`EquipmentStats`) from scratch on every equipment or progression change:

`physical_damage`, `magical_damage`, `attack_speed`, `crit_chance`, `crit_damage`, `attack_range`, `defense`, `hp_bonus`, `hp_regen`, `move_speed_bonus`, `elemental_damage`, `elemental_resistance`, `cooldown_reduction`, `max_spiritual_energy`, `skill_effectiveness`.

Because every recalculation starts from a fresh zeroed `EquipmentStats`, duplicate stacking is structurally impossible, and unequipping any weapon or artifact immediately removes 100% of its bonuses from `Player` and `SpiritualEnergySystem`.

---

## 14. Spiritual Energy Architecture

`SpiritualEnergySystem` (`res://scripts/spiritual_energy/spiritual_energy_system.gd`) manages Spiritual Qi independently of Player HP:

- Base pool `200.0`, base regeneration `14.0 / s`, expanded automatically by `EquipmentStats.max_spiritual_energy`.
- Consumed by active weapon skills (`K`), artifact actives (`1`–`4`), and combination techniques (`R`).
- Emits `energy_changed(current, maximum)` (bound to the cyan top-left QI bar in `PlayerHealthBar`) and `energy_insufficient(required, current)`.
- Regeneration pauses cleanly while `Player.is_dead` and resets cleanly on `Player.respawn()`.

---

## 15. Versioned Save / Load Data Structure

`EquipmentSaveSystem` (`res://scripts/core/equipment_save_system.gd`) serializes to human-readable JSON with `SAVE_VERSION = 1`:

```json
{
  "save_version": 1,
  "saved_at_unix": 1700000000,
  "equipment": {
    "unlocked_artifact_slots": 4,
    "cultivation_realm": 5,
    "cultivation_path": "sword_cultivation",
    "enhancement_materials": 5000,
    "owned_weapons": [],
    "owned_artifacts": [],
    "slots": { "0": "starter_w_0", "1": "starter_w_5", "2": "starter_a_0" }
  },
  "spiritual_energy": { "current_energy": 200.0 }
}
```

Legacy (`v0`) or partial save payloads missing `save_version`, `slots`, or optional progression keys are automatically migrated via `_migrate_payload()` with safe defaults.

---

## 16. Toggleable 11-Screen Cultivation Equipment UI

`EquipmentPanel` (`res://scenes/UI/equipment/equipment_panel.tscn`, `layer = 20`) stays **hidden by default** during exploration and toggles with `I` / `Tab` (closes with `Esc`). Updates are strictly event-driven (no per-frame rebuilding). It exposes all 11 screens:

1. **Equipment Slots** (8 slots, switch weapon, unequip, 15-stat summary, active synergies, unlocked combinations)
2. **Weapon Selection** (all 8 weapon categories with pixel-art icons)
3. **Weapon Info** (combat pattern, timing, reach, knockback, stats, lore)
4. **Artifacts** (all 8 artifact categories, passive/active specs, slot assignment)
5. **Enhancement** (Level Up + Safe Refinement with live success rate & milestones)
6. **Evolution** (multi-stage roadmap & Evolve button)
7. **Awakening** (requirement checklist & Awaken button)
8. **Weapon Spirit** (spirit identity, bond progress, Nurture Spirit, dialogue preview)
9. **Skill Tree** (all 12 skills per weapon with Unlock/Upgrade & Set Active)
10. **Elemental Info** (all 10 elements, status effects, matchups)
11. **Comparison** (side-by-side 15-attribute green/red stat delta comparison)

---

## 17. Future Expansion Guidelines

- **Adding a New Weapon / Artifact:** Create a new `.tres` (`WeaponData` / `ArtifactData`) in `res://resources/weapons/` or `res://resources/artifacts/`. `EquipmentDatabase` auto-discovers every `.tres` file in those folders — no player controller edits needed.
- **Enabling the 7th Divine Tier:** Toggle `enabled_in_current_version = true` inside `res://resources/rarities/rarity_divine.tres`.
- **Connecting Future Cultivation Realms / Inventory / Quests:** Drive `EquipmentManager.cultivation_realm`, `cultivation_path`, `unlocked_artifact_slots`, `enhancement_materials`, and `completed_quest_flags` from future progression managers, and connect to `equipment_changed`, `stats_recalculated`, and `progression_updated` signals.

---

## 18. Visual Upgrade & Verification Summary

- **Grand World Visual Upgrade (*Thanh Vân Tông*):** `forest_training_ground.tscn` now features a monumental northern **Grand Sect Temple**, animated **Mystical Sect Portal**, **Grand Stone Staircase**, flank **Sect Pavilions**, animated **Mountain Waterfalls**, **Cherry Blossom Trees**, glowing **Spiritual Crystals**, **Ancient Stone Bridge**, **Floating Stone Platforms**, carved **Courtyard Floor Medallion**, drifting mist wisps, and low-overhead spiritual qi + blossom petal particle emitters (`AtmosphereLayer` / `realm_atmosphere.gd`).
- **Combat VFX & Gameplay HUD:** Added `WeaponVfxBurst` (`weapon_arcs_sheet.png` — 8 distinct weapon rows × 4 frames) and `ArtifactSummonVfx` (finite-lifetime visual-only artifact summons). Redesigned `PlayerHealthBar` HUD with character portrait, level/realm header, HP/Qi bars, active weapon/artifact badges, live top-right mini-map (`HudMiniMap`), bottom-center **5 square clickable Artifact Quick Slots** with cooldown overlays & selection pop, compact combat log, quick action buttons, and overhead `TrainingDummy` HP bar.
- **Godot 4.7.2 Live Test Suites:**
  - **Master Weapon Suite:** 54/54 passed, 0 failed.
  - **Visual Upgrade & Artifact Redesign 20-Test Suite:** 27/27 assertions passed, 0 failed (`VISUAL_UPGRADE_SUITE: PASSED=27 FAILED=0`, `FINAL_SUITE_EXIT:0`), confirming 0 permanent orbiting artifacts, strictly 1 active artifact at a time, all 5 quick slots, weapon switching, cooldowns, Qi, animation cleanup, damage/HP/Space Rift/UI/Scene Restart/Save-Load, and visually verified via GPU screenshots.
- **Known Scope Boundaries (Future Interfaces Ready):**
  - Full enemy/boss AI, full multi-tab bag inventory, quest tracker, cultivation breakthrough UI, and full spirit NPC dialogue trees remain intentionally deferred with clean data interfaces (`ElementData.StatusEffect`, `completed_quest_flags`, `cultivation_realm`, `cultivation_path`, `WeaponSpiritData.can_interact()`).
- **Known Scope Boundaries (Future Interfaces Ready):**
  - Full enemy AI / boss elemental status receivers, full multi-page bag inventory, quest tracker, cultivation breakthrough UI, and full spirit NPC dialogue trees are intentionally deferred per project scope; clean integration interfaces (`ElementData.StatusEffect`, `completed_quest_flags`, `cultivation_realm`, `cultivation_path`, `WeaponSpiritData.can_interact()`) are already in place.
  - Player sprite currently uses the unified Unknown Cultivator attack animations (`attack_down/up/left/right`) paired with distinct per-weapon pixel-art slash VFX, projectiles, AoE formations, and weapon spritesheets (`assets/weapons/sheets/`) ready for future per-weapon character animation layers.
