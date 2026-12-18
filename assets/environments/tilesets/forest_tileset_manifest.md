# Forest Tileset Coordinate Manifest

- **Asset Path:** `res://assets/environments/tilesets/forest_tileset.png`
- **TileSet Resource:** `res://resources/forest_training_ground_tileset.tres`
- **Atlas Dimensions:** `256 x 192` pixels
- **Grid Layout:** `8 columns x 6 rows` (48 tiles total)
- **Tile Size:** `32 x 32` pixels
- **Atlas Source ID:** `0`
- **Texture Filtering:** Nearest-neighbor (`default_texture_filter=0`, mipmaps disabled)

---

## Row 0 — Grassland Variations (`GroundLayer`)

| Atlas Coords | Tile Name | Description | Collision |
| :--- | :--- | :--- | :--- |
| `(0, 0)` | Grass Base A | Natural mid-green meadow grass with subtle multi-tone turf weave. | None |
| `(1, 0)` | Grass Base B | Slightly lighter sunlit grassland variation. | None |
| `(2, 0)` | Grass Base C | Slightly deeper shaded forest-edge grass. | None |
| `(3, 0)` | Grass Clover Variation | Meadow turf with soft clover and leafy highlights. | None |
| `(4, 0)` | Grass with Fine Tufts | Natural grass tile accented with small grass blade clusters. | None |
| `(5, 0)` | Grass with White & Gold Wildflowers | Meadow grass dotted with small white and golden mountain flowers. | None |
| `(6, 0)` | Grass with Lavender Blossoms | Meadow grass with pale lavender Xianxia wildflowers. | None |
| `(7, 0)` | Mossy Dark Forest Grass | Deep shaded mossy turf used beneath dense pine and bamboo groves. | None |

---

## Row 1 — Dirt & Winding Path (`GroundLayer`)

| Atlas Coords | Tile Name | Description | Collision |
| :--- | :--- | :--- | :--- |
| `(0, 1)` | Dirt Base A | Earthy warm brown soil with natural pebbles and grain. | None |
| `(1, 1)` | Dirt Base B | Lighter packed ochre soil for the central training clearing. | None |
| `(2, 1)` | Dirt Path Center | Worn sandy-ochre footpath center for the courtyard walkway. | None |
| `(3, 1)` | Dirt-to-Grass Transition North | Dirt base with organic grass fringe along the top edge. | None |
| `(4, 1)` | Dirt-to-Grass Transition South | Dirt base with organic grass fringe along the bottom edge. | None |
| `(5, 1)` | Dirt-to-Grass Transition West | Dirt base with organic grass fringe along the left edge. | None |
| `(6, 1)` | Dirt-to-Grass Transition East | Dirt base with organic grass fringe along the right edge. | None |
| `(7, 1)` | Dirt Path with Stepping Stones | Packed dirt path embedded with three flat weathered stepping stones. | None |

---

## Row 2 — Stone Courtyard & Mossy Stone (`GroundLayer`)

| Atlas Coords | Tile Name | Description | Collision |
| :--- | :--- | :--- | :--- |
| `(0, 2)` | Stone Ground A | Cut ancient temple flagstones in weathered cool blue-gray stone. | None |
| `(1, 2)` | Stone Ground B | Weathered flagstone variation with subtle cracks and tonal wear. | None |
| `(2, 2)` | Stone Courtyard Carved Slab | Decorative square stone slab with traditional carved fretwork border. | None |
| `(3, 2)` | Mossy Stone A | Weathered flagstones with light forest moss growing in joints. | None |
| `(4, 2)` | Mossy Stone B | Heavily aged cracked stone covered with lush creeping moss patches. | None |
| `(5, 2)` | Stone-to-Dirt Edge Slab | Broken stone slabs embedded in dirt for natural courtyard transitions. | None |
| `(6, 2)` | Stepping Stones on Grass | Two rounded flat stepping stones set directly into meadow grass. | None |
| `(7, 2)` | Stone Border Trim | Carved stone courtyard curb/edging block with subtle moss. | None |

---

## Row 3 — Pond Water & Cardinal Shorelines (`WaterLayer`)

| Atlas Coords | Tile Name | Description | Collision |
| :--- | :--- | :--- | :--- |
| `(0, 3)` | Deep Water A | Deep tranquil teal-blue pond interior. | Full tile (`32x32`) |
| `(1, 3)` | Deep Water B | Deep pond water with gentle curved cyan ripples. | Full tile (`32x32`) |
| `(2, 3)` | Shallow Water | Brighter turquoise shallow pond water near banks. | Full tile (`32x32`) |
| `(3, 3)` | Water Ripples & Sparkle | Sunlit shallow water with calm cyan shimmer highlights. | Full tile (`32x32`) |
| `(4, 3)` | Shoreline North | Grassy/earthen bank on top transitioning into water below. | Water zone (`y: 10..32`) |
| `(5, 3)` | Shoreline South | Pond water on top transitioning into mossy bank below. | Water zone (`y: 0..22`) |
| `(6, 3)` | Shoreline West | Bank on left transitioning into shallow water on right. | Water zone (`x: 10..32`) |
| `(7, 3)` | Shoreline East | Water on left transitioning into bank on right. | Water zone (`x: 0..22`) |

---

## Row 4 — Pond Shoreline Corners (`WaterLayer`)

| Atlas Coords | Tile Name | Description | Collision |
| :--- | :--- | :--- | :--- |
| `(0, 4)` | Shoreline Outer Corner NW | Curved top-left bank wrapping around pond water at bottom-right. | Water quadrant (`x: 10..32, y: 10..32`) |
| `(1, 4)` | Shoreline Outer Corner NE | Curved top-right bank wrapping around pond water at bottom-left. | Water quadrant (`x: 0..22, y: 10..32`) |
| `(2, 4)` | Shoreline Outer Corner SW | Curved bottom-left bank wrapping around pond water at top-right. | Water quadrant (`x: 10..32, y: 0..22`) |
| `(3, 4)` | Shoreline Outer Corner SE | Curved bottom-right bank wrapping around pond water at top-left. | Water quadrant (`x: 0..22, y: 0..22`) |
| `(4, 4)` | Shoreline Inner Corner NW | Pond water with small land peninsula corner at top-left. | Full water L-polygon |
| `(5, 4)` | Shoreline Inner Corner NE | Pond water with small land peninsula corner at top-right. | Full water L-polygon |
| `(6, 4)` | Shoreline Inner Corner SW | Pond water with small land peninsula corner at bottom-left. | Full water L-polygon |
| `(7, 4)` | Shoreline Inner Corner SE | Pond water with small land peninsula corner at bottom-right. | Full water L-polygon |

---

## Row 5 — Transparent Ground Detail Overlays (`GroundDetailLayer`)

All tiles in Row 5 use transparent backgrounds and are designed to be painted on `GroundDetailLayer` above base terrain without obstructing movement.

| Atlas Coords | Tile Name | Description | Collision |
| :--- | :--- | :--- | :--- |
| `(0, 5)` | Grass Blades Cluster | Transparent overlay of crisp meadow grass blades. | None |
| `(1, 5)` | Wildflower Cluster | Transparent overlay of white, gold, and lavender wildflowers. | None |
| `(2, 5)` | Pebbles & Gravel | Transparent overlay of scattered small trail pebbles. | None |
| `(3, 5)` | Fallen Bamboo Leaves | Transparent overlay of golden-green fallen bamboo leaves. | None |
| `(4, 5)` | Moss Patch Overlay | Transparent mossy accent for aged stone or shady edges. | None |
| `(5, 5)` | Cracked Stone Accent | Single weathered stepping stone accent overlay. | None |
| `(6, 5)` | Pond Reeds / Sedge | Tall shoreline grass and tiny reed stalks for pond margins. | None |
| `(7, 5)` | Floating Lily Pad Pair | Small floating emerald lily pads for pond surface accents. | None |
