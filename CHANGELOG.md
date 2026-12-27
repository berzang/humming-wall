# Changelog

What changed from version to version. How to play: [README.md](README.md).

## 1.2 (27 December 2026)

Small defects found by playing.

### Fixed
- The Shadow Dash comes out behind an enemy, unless a wall is in the way. Before, a dash that ended inside one hurt the player.
- A dash back through a door right after entering no longer leaves the room through the wall.
- The Warden answers a player who rests on the boards or on the ledge at the door in his first phase, too.
- The glow of the strong strike goes out when Aren falls or mounts the horse.
- The line under the name of a boss no longer overlaps tips or stays in the next room.
- The controls menu mentions the strong strike.

## 1.1 (27 December 2026)

Changes after the first complete play test.

### New
- **Strong strike.** Hold the sword key until the blade shines, then let go: three times the damage, a longer reach
  and a step forward. He walks slowly while he gathers strength, and a hit breaks it. It has its own pictures.
  (`scripts/player.gd`, `_update_power`)
- **The strong strike breaks the shield** of the skeleton guard, who then stands open for 1.5 seconds. (`scripts/enemies/guard.gd`, `power_hit`)
- **Checkpoint in the mine.** A wagon stands at the start of the Singing Gallery. Before, dying in the mine led back to
  the hall in front of the Warden.

### Changed
- **Solid enemies.** The player and the enemies can no longer stand inside each other. Touching an enemy still hurts, and
  the Shadow Dash still goes through. Fast attacks of bosses pass through the player, so he is not pinned to a wall.
  (`scripts/player.gd`, `_keep_apart`)
- **The Warden's court is built for the fight.**
  - The boards are high enough now: his charge passes under them.
  - Running into a wall stuns him, and stunned he takes extra damage.
  - Three lamps hang from the ceiling. An arrow cuts the rope; the lamp hurts and stuns him.
  - He always opens with the charge, and short tips explain how to answer.
  - 40 health instead of 44.

### Removed
- The frost wolf, with its code and pictures. A goblin took its place in the Crystal Mine.

### Fixed
- Floating texts in rooms with a thick ceiling were placed at the ceiling and never seen. Two thoughts of Aren in
  the Cells appear now.

### Tests
- `tests/solid_test.gd`: nobody walks through anybody, the dash does, boards, walls and lamps in the Warden's court.
- `tests/power_test.gd`: the strong strike, the shield, the checkpoint.

## 1.0 (26 December 2026)

The Humming Wall, built on our first version "Son Yemin".

- New story: Aren looks for Runa, his fiancée, and the people of his town.
- 14 new rooms instead of the 22 old ones, with a horse ride out of the falling mine.
- Pixel art and animations instead of figures drawn by code.
- Three bosses: the Warden, the Raven, and Morvath with three phases.
- Bow, block and perfect block; five people to free, each one changes the town.
- Turkish and English, Easy and Normal, keyboard, mouse and controller.
- New music and softer sound effects.

## Son Yemin (20 December 2026)

The first version: 22 rooms, three bosses, shop, map, saving and controller support.
