# Blocky Blaster - Complete Per-Block Visual Effects Specification

This document catalogs **every gameplay state, special block, boss hazard, floor tile, board manipulation, and boost-card mutation** that affects individual wooden blocks on the board, and specifies the exact per-block graphic applied directly to each affected block.

---

## 1. Persistent On-Block States (Rendered Continuously on Each Block)

| State / Condition | Source | Per-Block Graphic Applied |
| :--- | :--- | :--- |
| **Frozen (`armor.has(i)`)** | Fridge-Box Monster boss, Meteor Shortcut frost | **3D translucent glacial-blue ice cube shell** encasing the 3D wooden cube in `Diorama3D`, plus hand-drawn crystalline frost veins, glossy white ice corners, snow-dusted top rim, and tiny icicles along the front wall. |
| **On Fire / Burning (`s == 8` or `tile["burn"] == true`)** | Fire block (`s=8`) & surviving blocks caught in its 3×3 flame ring | **Multi-layered flickering vermilion/amber/gold flames** burning directly off the block top, warm charred 3D wood glow, and rising embers. Stored **directly on the block dictionary** (`tile["burn"]`) so flames travel with the exact block through Rotate 90°, Drop Gravity, Solar Wind, Gravity Pull, 3-Layer deck switches, and Save/Resume. Synchronized strictly to the **1-move Fire bonus duration**: clearing a burning block on the next move pays the `+20` Fire bonus with a flare (`fire_clear`); otherwise it extinguishes with a gentle smoke puff (`extinguish`) the moment the bonus expires. |
| **Electrified (`s == 3` or standing on Conduit)** | Lightning block (`s=3`), Spark Conduit floor tile | **Crackling cyan-white zig-zag static arcs** dancing across the block edges. |
| **Lit Bomb Fuse (`s == 0`)** | Bomb block | **Sizzling orange-gold fuse sparks** sputtering off the sticker fuse on the block top. |
| **Swirling Void (`s == 9`)** | Black Hole block | **Slowly rotating dark torn-paper void vortex** pulling tiny chalk specks inward across the block face. |
| **Wobbly Jelly (`s == 13`)** | Jelly block | **Living 3D squash-and-stretch wobble** directly on the 3D wooden cube mesh. |
| **Rainbow / Vortex Prism (`s == 4`, `s == 18`)** | Rainbow & Vortex wild blocks | **Soft cycling pastel prism shimmer** framing the block top edge. |
| **Lunar Charged (`s == 1`, or `s == 2` when `moon == true`)** | Moon & Moon-charged Star blocks | Soft silver lunar halo on Moon; **pulsing golden starlight aura** on every Star block while lunar charge is active. |
| **Foil Glint (`s == 5, 6, 10, 25`)** | Gold, Diamond, Multiplier (`×2`), Lucky blocks | Periodic diagonal metallic craft-foil sparkle glints across the block. |
| **Frost Rime (`s == 7`)** | Ice-chain block | Crisp pale-blue frost border and twinkling micro-snowflakes on the block edges. |
| **Rocket / UFO Ready (`s == 15, 32`)** | Rocket & Saucer/UFO blocks | Subtle launch vibration / cyan saucer hover rim glow on the block. |
| **Lunar Eclipsed (`boss == "Cardboard Moon"` & `c == dim`)** | Cardboard Moon boss (until lifted) | **Darkened cool-indigo 3D wood material** (`Diorama3D`) + subtle dusky shadow veil across every block of the eclipsed color. |
| **Spotlight Boosted (`c == spot_gem`)** | Active stage Spotlight color | Subtle warm golden corner shimmer glints on matching blocks. |
| **Dual-Color Fused (`c2 >= 0`)** | Two fused half-triangles | Split two-color 3D painted wooden cube with crisp diagonal seam highlight. |
| **Half-Triangle Wedge (`h in 1..4`)** | Triangle pieces / cracked ice blocks | True 3D half-cube wooden wedge; diagonal edge glows gold when hovering a matching partner. |

---

## 2. Tactical Floor Tiles & Boss Markers

| Floor / Board Feature | Source | On-Cell Graphic Applied |
| :--- | :--- | :--- |
| **Gold Star Tile (`star_tiles`)** | Stage generator / Crystal Bloom | Warm cream glow pad + 3D gold foil star + shimmering corner ticks; golden burst when triggered. |
| **Spark Conduit Tile (`conduit_tiles`)** | Stage generator / Crystal Bloom | Electric sky-blue coil pad with pulsing zig-zag spark emblem; zaps entire column when triggered. |
| **Bottle-Cap Vault (`vault_tiles`)** | Stage generator | Warm brass-tinted pad + bottle-cap seal; cracks open with spinning metallic cap burst when cleared. |
| **Twin Warp Pads (`warp_pads`)** | Stage generator (Stage 2+) | Matching swirling purple-cyan chalk portal rings with orbiting chalk dots; paint-splash arc connects twin pads when transferring color. |
| **Paper-Ball Target (`meteor_target`)** | Paper-Ball Tosser boss | Pulsing crimson hand-drawn chalk crosshair & target shadow on the square where the crumpled paper block will land. |

---

## 3. All 33 Special Block Effects (Per-Block Trigger Animations)

| ID | Name | Mechanical Effect | Per-Block Visual Action Executed on Affected Blocks |
| :-: | :--- | :--- | :--- |
| 0 | **Bomb** | Blasts 3×3 ring | **Blocks crack & break apart**: hot blast flash, wood-fracture cracks, and each destroyed cube shatters into 4 tumbling colored wood chunks + craft smoke puff. |
| 1 | **Moon** | Charges next Star (+450) | Expanding silver crescent pulse wave from the Moon block + silver sparkles lighting up Star blocks. |
| 2 | **Star** | +150 (+450 lunar charged) | Expanding golden paper-star burst & foil confetti right off the block. |
| 3 | **Lightning** | Zaps entire column | **Electric column strike**: jagged cyan-white bolt snakes down the column; each hit block jitters with electric arcs before snapping into blue-white sparks. |
| 4 | **Rainbow** | Wild color +70 | Cycling pastel prism ring + rainbow craft confetti off the block. |
| 5 | **Gold** | +125 bottle-cap bonus | Spinning golden foil bottle-cap pop + warm amber glints off the block. |
| 6 | **Diamond** | ×1.5 move multiplier | Crisp cyan-white faceted diamond flash + floating `×1.5` stamp right on the block. |
| 7 | **Ice** | Flood-clears connected matching-color chain | **Freezes & shatters chain**: rapid icy frost wave freezes each connected block in sequence, then shatters each into flying translucent blue ice shards! |
| 8 | **Fire** | Ignites 3×3 ring (+20 bonus when cleared on next move / +500 vs Freeze-Tag) | **Catches blocks on fire**: fiery flame wave erupts across the 3×3 ring; surviving blocks gain tile-bound `burn` status with live flickering flames & glowing 3D wood for 1 move (following the block across rotations/gravity/layers) and extinguish with a smoke puff when the bonus expires! |
| 9 | **Black Hole** | Blasts 5×5 crater | **Vortex suction**: swirling torn-paper dark void opens at the center while every block in the 5×5 crater twists, shrinks, and spirals inward into the hole! |
| 10 | **Multiplier** | ×2 move multiplier | Bright golden-amber shockwave + floating `×2` stamp popping off the block. |
| 11 | **Clone** | Repeats last special bonus | Ghostly double-outline echo copies pop outward from the block with shimmering sparkles. |
| 12 | **Laser** | Horizontal beam hitting first matching color per row | **Laser slice**: crisp crimson beam sweeps across targets; each hit block splits cleanly in two along the laser sear line and slides apart! |
| 13 | **Jelly** | Random +0..+500 mystery bonus | Translucent bouncy jelly rings wobble outward + mystery pop burst right on the block. |
| 14 | **Echo** | Warps 3×3 blast to mirrored cell | Glowing purple-cyan warp arc leaps from the block to its mirrored cell, where affected blocks shatter into wood chunks! |
| 15 | **Rocket** | Blasts whole row + neighbors | **Cardboard rocket launch**: die-cut rocket streaks across the row with flame trail, igniting and shattering each block in sequence into flying wood chunks! |
| 16 | **Meteor** | +3 pts per empty cell | Warm orange meteor-streak shower converging onto the block with golden impact sparks. |
| 17 | **Treasure** | Blasts surprise 3×3 ring | Sparkling treasure-chest burst marks the surprise ring and shatters affected blocks into wood chunks + gold foil stars! |
| 18 | **Vortex** | Wild majority color +90 | Swirling pastel-gold paper spiral spin right on the block. |
| 19 | **UFO (Points)** | +85 per special triggered | Shimmering saucer pulse rings radiating from the block. |
| 20 | **Portal** | Blasts 8-way star cross | **8-way laser star slice**: radiant 8-direction beam cuts across rows, columns & diagonals, slicing every hit block in half! |
| 21 | **Prism (`\`)** | Diagonal beam TL→BR | **Diagonal prism cut (`\`)**: luminous rainbow-cyan beam slices diagonally, splitting every hit block cleanly in two! |
| 22 | **Magnet (`/`)** | Diagonal beam TR→BL | **Diagonal magnetic cut (`/`)**: electric magenta-blue beam slices diagonally, splitting every hit block cleanly in two! |
| 23 | **Crown** | Blasts farthest occupied corner | Golden targeting arc leaps straight to the farthest corner block and shatters it into golden wood chunks! |
| 24 | **Supernova** | Echoes last cleared line pts | Warm supernova gold-coral shockwave rings expanding off the block. |
| 25 | **Lucky** | 1-in-5 +1,500 jackpot (+50) | Four-leaf/starburst foil pop (massive golden jackpot fountain when 1-in-5 hits!). |
| 26 | **Time** | Chains & clears all Time blocks | Cyan clockwork pulse rings link every Time block across the board and shatter them in sync! |
| 27 | **Paint (Chain)** | Triggers all other specials on board | Golden chain-reaction arcs fire from the block to every other special block on the board! |
| 28 | **Galaxy** | Paints 3×3 neighbors to match color | **Wet paint splatter**: brush-splatter droplets & paint rings in the block's exact color splash across all 8 neighboring blocks! |
| 29 | **Comet** | Blasts every block of its color | Streaking icy-gold comet tails zip from the block to every matching-color block and shatter them into wood chips! |
| 30 | **Swap (Time +2s)** | +2s in Rush (+120 pts else) | Cyan clock-sweep ring + crisp `+2s` / `+120` chime burst right on the block. |
| 31 | **Shield (Time +4s)** | +4s in Rush (+180 pts else) | Bright double cyan clock-shield ring + `+4s` / `+180` burst right on the block. |
| 32 | **Saucer (UFO Beam)** | Beams up fullest column | **UFO tractor beam abduction**: glowing mint-cyan tractor beam drops down the fullest column; every block wobbles, levitates upward, shrinks, and beams away! |

---

## 4. Board, Boss, Fusion & Boost-Card Block Effects

| Event | Source | Per-Block Visual Action Executed |
| :--- | :--- | :--- |
| **Ice Armor Cracked** | Any line/blast hitting an `armor` block | **Ice shatters off the block (zero wood breakage)**: crisp frost crack flash + 8 flying translucent ice shards burst off the block as it survives and reveals the half-block (`h = 1`) beneath. |
| **Burning Block Cleared / Extinguished** | Clearing a `tile["burn"]` block on its active move, or end of move when burn expires | **Flare or smoke puff**: clearing pays `+20` Fire bonus with a golden-amber ember burst (`fire_clear`); surviving past its 1-move bonus cleanly extinguishes with rising craft smoke puffs (`extinguish`). |
| **Triangle Fusion** | Dropping matching half-triangle (`joins`) | **Wood-weld seam flash**: golden spark line zips along the diagonal seam + bouncy 3D pop! |
| **Line Clear (Normal / Pure / Quad)** | Completed rows & columns | **Staggered domino wood-block pop**: sequential pop wave across the row/column (golden foil wave for Pure, rainbow wave for Quad) breaking each cube into painted wood chips & foil stars. |
| **Paint Cards & Warp Transfer** | `Topaz Splash`, `Emerald Column`, `Sapphire Wave`, `City Lights`, `Warp Pads`, `Ruby Shift`, `Quad Brush`, `Chameleon`, etc. | **Wet paint splatter**: colored paint droplets & splash rings coat every repainted block directly! |
| **Armed Rocket / UFO** | Player-triggered Cardboard Rocket (`armed=1`) or Toy UFO (`armed=2`) | Full **Rocket row blast** (`rocket_blast`) or **UFO column abduction beam** (`ufo_beam`) directly on the affected blocks! |
| **Block Slide / Gravity / Rotate** | `Solar Wind`, `Gravity Pull`, `Rotate Board 90°`, `Drop Gravity` | Crisp **chalk motion trails** streaking from each block's old square to its new square + bouncy landing squash! |
| **Paper-Ball Drop** | `Paper-Ball Tosser` boss | Crumpled paper-puff impact ring & bounce directly on the newly landed block! |
| **Wild Spark Upgrade** | `Wild Spark` active button | Golden sparkle arcs strike each plain block transformed into a special block! |
| **Boost Blast Cards** | `Ruby Burst`, `Topaz Rim`, `Mirror Lake`, `Sapphire Jet`, `Rocket Fuel`, `Alien Tax` | Every blasted block executes its matching shatter / rocket / UFO beam / mirror-echo destruction animation! |

---

## 5. Visual Consistency & Chain-Reaction Guarantees

1. **Single Definitive Destruction Ownership (`claim_destroy_cells` + `_can_destroy_visually`)**: Every destroyed block is atomically claimed at most once per move in `GameEngine` and double-checked in `BlockEffects`, so overlapping explosions (e.g. a Bomb inside a cleared row, or two overlapping Bombs) never break the same wooden block twice.
2. **Surviving Armored/Frozen Blocks Never Break Wood**: Blocks protected by `armor` are excluded from wooden shatter claims and only emit `ice_crack` translucent ice shards while surviving on the board as `h = 1`.
3. **Synchronized Tile-Bound Fire Lifecycle (`tile["burn"]`)**: Burning visuals live directly on each block dictionary (`burn` + `burn_move`) rather than board coordinates - traveling faithfully across Rotate 90°, Drop Gravity, Solar Wind, Gravity Pull, 3-Layer deck switches, and Save/Resume, and extinguishing cleanly with smoke puffs the exact move the `+20` Fire bonus ends.
4. **Deliberate Chain-Reaction Sequencing (`step * 0.38s`, `0.18s` in Reduced Motion) + Responsive Next-Move Acceleration**: Every blast and special carries its causal depth `step` (e.g. Row `step 0` → Bomb `step 1` → Lightning `step 2` → Rocket `step 3` → UFO `step 4`). Intact wooden block proxies (`pending_blocks`) hold delayed targets visibly in place with their stickers until their exact wave hits. To keep gameplay snappy and prevent placing a new block underneath an unfinished prior animation, grabbing/dragging the next piece smoothly fast-forwards remaining chain delays (`accelerate_pending` to `<= 0.14s`), and dropping a piece immediately flushes all stale `pending_blocks` proxies (`finish_before_next_move`) before the new move's visuals spawn. Transient VFX also clear cleanly on 3-Layer deck switches.
