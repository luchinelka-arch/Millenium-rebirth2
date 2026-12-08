# Millennium Rebirth V51.2 — Battle Hall implementation pass

## Applied changes

- Replaced `assets/ui/custom/battle_hand_table_v512.png` with a new dark-gothic pixel-art altar surface: carved stone front, candle clusters, violet runic circle, and a stronger physical edge.
- Reworked `refresh_hand()` into a centered fanned layout. At 5+ cards the cards overlap; outer cards rise along an arc and rotate slightly. Hover raises the active card's draw order and scales it up.
- Changed the hero HP fill from green to warm red-orange. Existing blue block fill remains a separate layer.
- Moved the energy crystal panel to the left edge of the card fan and added a contextual gold tooltip. The potion bag retains its existing count/usage tooltip.
- Changed the hero combat line to suppress zero strength/zero block and show nonzero block.
- Changed enemy combat text to one concise attack line and to omit zero block, removing the duplicated action/attack number from that label.
- Removed the hold-R three-second restart behavior and its hint. R now opens a confirmation dialog; only confirming starts a new run.
- Added a contextual end-turn tooltip with the first living enemy's next intent and the SPACE hint.

## Preserved

- Existing combat functions, card definitions, damage values, energy costs, enemy definitions, save format, and turn-end callback.
- Existing battle table asset path and import metadata so the project continues to load the asset at the same resource path.

## Not yet implemented in this pass

- Full card drag-and-drop targeting, discard zone and first-battle tutorial.
- Charge-on-rune-circle mechanic (requires a designed resource/cost rule).
- Converting the energy and gold HUD into fully diegetic physical altar props; energy is repositioned beside the fan, while the gold counter remains in the top HUD.
- Enemy block/HP overlay redesign, all top navigation icons/hotkeys, full animation pass, and automated tests.

## Validation

- Source-level checks and asset dimensions were inspected after editing.
- Godot 4.7.2 completed a clean headless asset import and editor validation with no script parse errors. The game was launched under a virtual display and the main menu, race selection, prologue and map/camp/treasure screens were visually inspected. The runtime environment emitted only expected Vulkan/audio fallback warnings. A full battle-state screenshot and end-to-end combat interaction test are still outstanding.

## Follow-up geometry and runtime verification

- Moved the altar top edge to `VH - 310` while the hero and enemy ground baseline remains `VH - 345`. This leaves a 35px clearance below both character foot baselines, so the altar does not cover the combat field or character sprites.
- Kept the hand viewport separate from the altar layer; cards render above the altar and the end-turn button remains independently placed at the lower-right.
- Fixed the fan's vertical offset so complete cards remain inside the clipped hand viewport instead of losing their lower edge.
- Captured a live Godot 4.7.2 battle preview at 1280x720. The screenshot shows the character/enemy silhouettes above the altar edge, five cards fully visible on the altar, energy and potion controls on the left, and the end-turn control on the right.
- Runtime launch completed without GDScript parse errors. The environment emitted expected headless/Xvfb audio-device warnings; audio fell back to the dummy driver. No combat-script runtime error appeared in the preview log.
