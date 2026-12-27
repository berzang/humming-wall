# The Humming Wall

A 2D metroidvania made with Godot 4.8. Aren comes home from hunting and finds his town empty: Morvath's soldiers have taken
everyone to the mine under the castle, Runa among them. He goes down to bring them home (story notes, with spoilers: `scripts/story/README.md`).

The world has 14 rooms: the wood, the town (2), the graveyard, the dungeon (3, the Warden), the mine (4, the Raven), the escape on horseback and the castle (2, Morvath).
The rooms of the first version are kept in `scripts/world/old_rooms.gd`. The game does not show them, only the tests still use them.

- **Track:** 2D
- **What is new:** [CHANGELOG.md](CHANGELOG.md)
- **Run:** open `project.godot` in Godot 4.8 and press F5

**Languages:** Turkish and English. Change it on the title screen or in Esc > Language. All Turkish texts: `scripts/story/turkish.gd`.

## Controls

| Action | Keyboard + mouse | Keyboard only | Controller (Xbox) |
|---|---|---|---|
| Move | A / D (or arrows) | Arrow keys | Left stick / D-pad |
| Jump | Space | Z | A |
| Sword | Left click (hold W / S to aim) | X (hold up / down to aim) | X |
| Strong strike | Hold left click, then let go | Hold X, then let go | Hold X, then let go |
| Bow | Right click, the mouse aims (hold: strong shot) | A: finds the target by itself, arrow keys change it (hold: strong shot) | RB, finds the target, right stick aims |
| Block | Q (at the last moment: perfect block, stuns) | C | LT |
| Shadow Dash | Shift | Left Shift | RT |
| Potion | R | V | Y |
| Interact | E | Up | Up |
| Map | Tab | Tab | LB |
| Menu | Esc | Esc | Start |

Keyboard only is the default. The layout is chosen in Esc > Controls > Layout. Controls can be changed in Esc > Controls, volume in Esc > Sound.

## Features and rubric

| Criterion | In the game | File |
|---|---|---|
| Enemy AI | Bat: patrol, chase, flee; line of sight and A* path finding | `scripts/enemies/flyer.gd`, `room.gd` (`find_path`) |
| | Goblin: patrol, chase, wind-up, cut, hop back; a hit breaks its attack | `crawler.gd` |
| | Skeleton guard: shield, counter-attack after two blocked hits; a strong strike breaks the shield | `guard.gd` |
| | Burning ghoul, vanishing cultist, ice eye | `ghoul.gd`, `cultist.gd`, `ice_eye.gd` |
| Variety | Bow with a quiver: quick and strong shots; sword hits give arrows back. Arrows cut down hanging lamps (one breaks the boards over the grave) and knock down icicles | `arrow.gd`, `chandelier.gd`, `icicle.gd` |
| | Horse ride out of the falling mine; five people to free, each one changes the town (smith: better blades, archer: more arrows, healer: one more tonic, fiddler: music); crystal walls and climbing with the pick; Easy and Normal | `ride.gd`, `captive.gd`, `people.gd`, `cracked_wall.gd` |
| | 3 bosses. The Warden: 3 phases, 7 attacks; his court is made for the fight: high boards over his charge, walls and falling lamps that stun him. The Raven. Morvath, the god-king: 3 phases that play differently (duel, storm, light), 11 attacks written as lists of steps, short scenes between the phases | `warden.gd`, `raven.gd`, `god_king.gd`, `king_pillar.gd`, `king_blade.gd`, `king_shard.gd` |
| | Values that can be tuned in the Inspector | `resources/*.tres`, `@export` fields |
| Control and feel | Strong strike: hold and let go, three times the damage, slow walk while gathering, a hit breaks it (`player.gd`, `_update_power`). Solid enemies: nobody walks through anybody, only the dash does (`player.gd`, `_keep_apart`). Coyote time, jump buffer, acceleration, screen shake, hit stop, slow motion, tutorial | `scripts/player.gd`, `world.gd` |
| Game loop | Title, pause, game over, ending, saving | `world.gd`, `game.gd`, `ending.gd` |
| Level design | 14 rooms, one road with a loop: the gate of the castle opens from the inside. Two new abilities: dash and the pick (wall jump, breaks crystal) | `scripts/world/rooms.gd`, `gate.gd`, `cracked_wall.gd` |
| Town | Dark and empty at first. A street lamp burns for everybody who is home | `home_lamp.gd`, `talker.gd`, `captive.gd` |
| Story | Things to look at in the rooms, people who talk, an ending that counts who came home | `scripts/story`, `note.gd`, `ending.gd` |
| Tilemap | TileMapLayer with 7 TileSets; tiles are chosen from their neighbours | `room.gd` (`_build_tiles`, `_pick_tile`) |
| Animation | AnimatedSprite2D with SpriteFrames for Aren, Runa and every enemy | `figure.gd`, `resources/anim` |
| Visuals | Pixel art (Aren, Runa, Morvath and the throne hall are drawn by our own Python tools in `tools/`), parallax backgrounds, lights, particles, boss outline shader | `backdrop_layer.gd`, `shaders/boss.gdshader` |
| Physics | Gold, chests, cages that break, crystal walls, spikes, one-way platforms, icicles | `scripts/pickups`, `room.gd` |
| Interface | One style for all menus (`ui_style.gd`); hearts, arrows, gold, quests, boss health bar, shop, a map drawn on old paper; keyboard and controller | `scripts/ui` |
| Audio | 10 music tracks that share one tune (Runa's waltz) and fade into each other, 17 effects, volume settings | `scripts/autoload/sound.gd`, `tools/music` |

## Tests

`tools/run_tests.sh` runs all automatic tests side by side (Linux), `tools/run_tests.ps1` is the Windows version.

## Credits

- Art: see [assets/CREDITS.md](assets/CREDITS.md).
- Music: written for this game as notes in `tools/music/compose.py`, played with the instruments of GeneralUser GS by S. Christian Collins.
- Sound effects: made with `tools/music/effects.py` from the same instruments (`tools/gen_sounds.js` made the old ones).
- Fonts: Jacquard 12 (titles) and Jersey 10 (text), both SIL Open Font License, see `assets/fonts`.
