# Microwave a Meal

You stand in front of a microwave and wait for dinner. That is the game.

**Cook** a dinner (Heat, levels, luck) → **serve** it at the Dinner Rush (Tips, and it is gone) → cook the next one from scratch → **Mystery Meal** → **Overload** (rebirth), then back to your own kitchen, permanently stronger. At 1, 3, 6, 10, 15, 21, 28, 36 and 45 rebirths that kitchen turns into the next theme by itself, from Student Flat to Black Hole. Spare Tips go on kitchen upgrades (this run) or on Food Buddies and Aromas (forever).

While you wait there is plenty to do for bonus Heat: tap a spark, calm a pot, silence the smoke alarm, swat a fly, stop a countdown at 1.00, stir, break the ice, punch in a time, wipe the door, catch popcorn or answer a very quick question. Each one done also makes that dinner 5% luckier, up to 50%. Ignoring them costs nothing. Every customer in a Dinner Rush is served faster than the last, up to 3x.

- **One dinner, one rush:** serving uses the dinner up, even if you walk off halfway. A rebirth takes about five dinners.
- **Dinner rolls:** a dinner rolls "1 in N" once, just as serving starts, from 1 in 1 to past 1 in 10,000,000,000. It stays that rare for the whole rush: the food looks it, and every Tip is multiplied, from x1.2 to x250,000. Every result holds still on screen for over a second.
- **Luck:** a dinner gets luckier as it cooks, up to x50 when it is done. The LUCK menu has the upgrades (Lucky Ladle and Fortune Cookies for Tips, Four-Leaf Fork and Lucky Fork for Golden Forks) and shows your chances. A player's first rush has another x4.
- **Cutscenes** from 1 in 100 up, longer and stranger with every zero. The last three (Glitched, Infinite and Homemade) each have a finale of their own. Players can skip them. From 1 in 10,000 the whole server hears about it.
- **Good spins** get one too: Epic and better Food Buddies and Aromas, or Legendary and better when spinning ten at a time or on Auto Spin.
- **The odds are real.** The menu board over the counter lists them, and the playtest checks them.

- **Power Surge:** every 10 minutes everyone on the server gets 2x Heat for a minute, plus 0.1x for each extra person waiting.
- **Friends:** +10% Heat for each Roblox friend in the same server.
- **Buddy book:** +2% Heat forever for each buddy, Golden, Burnt and secret dinner found.
- **Secret dinners:** 1 in 20 dinners that reach max level while waiting is something else, and pays a Golden Fork.

## Open it in Roblox Studio

1. In this folder run `rojo serve` (port **34872**, the Rojo default; stop any other Rojo server first).
2. In Studio open a **new Baseplate** place, then Plugins → Rojo. Keep the default `localhost` and **34872**, and press Connect.
3. Press Play. The map is built when the game starts, so the place looks empty until then.

To see any cutscene or try any mini-game without waiting for luck, press **TEST SCENES** on the right of the screen while playing in Studio. That button does not exist in the published game.

## Before publishing

- Dinner rolls are free, so everyone gets them. If you ever sell luck or rolls for Robux, Roblox wants the real odds shown and the feature off where paid random items are barred, the way spins use `canSpin`.
- Set max players to **8** (one kitchen each; `KITCHEN_COUNT` in Config). The restaurant is built for exactly that many.
- The art is packed into scripts and drawn with `EditableImage`; published games need the **Allow Mesh / Image APIs** setting. Or upload `assets/images/*.png` and paste the ids into `src/shared/AssetIds.luau`. Without either, the game falls back to emoji.
- Game passes are off until you create them and paste their ids into `Config.Passes`.
- Kitchen badges are off until you create them and paste their ids into `Config.KitchenBadges`, in kitchen order.
- The rebirth leaderboard and analytics (new player funnel, Overloads, first spin, daily claims) start by themselves once published. Studio uses a separate board and sends no analytics.
- Saves use ProfileStore. Unpublished places keep progress in memory only; Studio uses a separate store from live players, and only if **Studio Access to API Services** is on in the Security settings. Without it every play in Studio starts from nothing.
- `assets/images/game_icon.png` and `thumbnail.png` are for the store page.

## Tuning (all in `src/shared/Config.luau`)

- Dinners take too long: lower `DinnerHeat` for that rebirth. This is the main dial.
- Too many or too few dinners per rebirth: `MysteryRuns`.
- Big rolls are too rare or too common: `MEAL_LUCK`. Luck upgrades: `luckBoost`, and their prices in `Upgrades` and `Perks`. What rolls pay and how long they show: `Rolls`. Which ones get a cutscene: `SCENE_TIER`, and for spins `SPIN_SCENE`. How long results stay up: `RESULT_HOLD`.
- The size of the restaurant and where things stand: the map section at the end. `ROOM` and `KITCHEN_SIZE` have to keep fitting each other.
- Nobody spins: lower the `Machines` costs before touching odds.
- Dinner Rush speeds up too much or too little: `RUSH_SPEEDUP` and `RUSH_MAX_SPEED`.
- Waiting moments are too rare or too generous: `MOMENT_GAP`, `Moments` and `TimerGrades`. What they do for luck: `CARE_LUCK` and `CARE_MAX`. The quiz questions are in `src/shared/Quiz.luau`.
- Social and collection bonuses: `SURGE_*`, `FRIEND_BONUS`, `BOOK_BONUS` and `SECRET_CHANCE`.
- Daily rewards: `DailyRewards`, as shares of one full Dinner Rush.
- Keep `INSPECTOR_PICKINESS` at about 1.5; much higher and Seasoning does nothing at 0, 1, 3 and 6 rebirths.
- Late rebirths drag: lower the later `DinnerHeat` values. Do not raise microwave multipliers.
- What a night away is worth: `LEFTOVER_VALUE`.

## Where things are

| Path | What |
|---|---|
| `src/shared/Config.luau` | every number, formula and map position |
| `src/shared/Models/` | microwaves, kitchen themes, food, buddies and decor (made with Codex), secret dinners, and the restaurant's furniture |
| `src/shared/Posters.luau` | the motivational posters: words, picture and colours. The first eight hang in the kitchens |
| `src/server/World.luau` | builds the restaurant: light, room, counter, Overload and kitchens. The light is set when the game starts, so changing Lighting in Studio does nothing |
| `assets/images/` | source art (made with Codex); run `npm run images` in `tools/` after changing it |
| `src/server/` | rules, map, saves, spins, leaderboard, analytics |
| `src/server/Libs/ProfileStore.luau` | third-party save library by loleris (MAD STUDIO) |
| `src/client/` | HUD, menus, waiting moments, microwaves, customers, buddies, explosions |
| `src/client/Cutscene.luau` | runs the cutscenes. `SceneKit` is the toolbox, `SceneStage` the dinners, `SceneFinales` the three rarest, `SpinScene` the Buddies and Aromas, and `SceneScreen` the words and effects on top |
| `src/client/Moments.luau` | things to do while waiting; the ones on a card are in `MiniGames` |
| `src/client/Rarity.luau` | what a rare roll does to the food |
| `tests/run-playtest.ps1` | plays the whole loop, everything around it, every roll and cutscene, dying and cheating, and takes pictures of the restaurant, in five Studio windows at once with short timers (`-Parts loop`, `extras`, `rolls`, `trouble` or `look` for one). `-Parts duo` plays with two players |

## Sound

- Music: six bossa nova tracks by APMOfficial, from the library Roblox licenses for any experience. Change the list or volume in `src/client/Music.luau`. Players switch it on or off with the MUSIC button, and the choice is saved.
- Microwave (door, keypad, hum, sizzle, popping, ding, done beeps) and Overload: ProSoundEffects, listed with volumes in `src/client/Sounds.luau`.
- Cutscenes: drum roll and winning stings by APMOfficial, same licence as the music, in `src/client/Sounds.luau`.
- Footsteps: "Foot Stomp 1-7" by ProSoundEffects, same kind of licence. Volume and pitch per floor type are in `src/client/Footsteps.luau`.
