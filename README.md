# Microwave a Meal

You stand in front of a microwave and wait for dinner. That is the game.

**Wait** (Heat) → **level up** (Flavour) → **Dinner Rush** (Tips) → **Mystery Meal** → **Overload** (rebirth), then back to your own kitchen, permanently stronger. At 1, 3, 6, 10, 15, 21, 28, 36 and 45 rebirths that kitchen turns into the next theme by itself, from Student Flat to Black Hole. Spare Tips go on kitchen upgrades (this run) or on Food Buddies and Aromas (forever).

While you wait, small things turn up for bonus Heat: a spark to tap, a pot boiling over, a smoke alarm to silence, or a countdown to stop at 1.00. Ignoring them costs nothing. Every customer in a Dinner Rush is served faster than the last, up to 3x.

- **Power Surge:** every 10 minutes everyone on the server gets 2x Heat for a minute, plus 0.1x for each extra person waiting.
- **Friends:** +10% Heat for each Roblox friend in the same server.
- **Buddy book:** +2% Heat forever for each buddy, Golden, Burnt and secret dinner found.
- **Secret dinners:** 1 in 20 dinners that reach max level while waiting is something else, and pays a Golden Fork.

## Open it in Roblox Studio

1. In this folder run `rojo serve` (port **34872**, the Rojo default; stop any other Rojo server first).
2. In Studio open a **new Baseplate** place, then Plugins → Rojo. Keep the default `localhost` and **34872**, and press Connect.
3. Press Play. The map is built when the game starts, so the place looks empty until then.

## Before publishing

- Set max players to **8** (one kitchen each; `KITCHEN_COUNT` in Config).
- The art is packed into scripts and drawn with `EditableImage`; published games need the **Allow Mesh / Image APIs** setting. Or upload `assets/images/*.png` and paste the ids into `src/shared/AssetIds.luau`. Without either, the game falls back to emoji.
- Game passes are off until you create them and paste their ids into `Config.Passes`.
- Kitchen badges are off until you create them and paste their ids into `Config.KitchenBadges`, in kitchen order.
- The rebirth leaderboard and analytics (new player funnel, Overloads, first spin, daily claims) start by themselves once published. Studio uses a separate board and sends no analytics.
- Saves use ProfileStore. Unpublished places keep progress in memory only; Studio uses a separate store from live players.
- `assets/images/game_icon.png` and `thumbnail.png` are for the store page.

## Tuning (all in `src/shared/Config.luau`)

- Players quit before the first Overload: lower `Density` for rebirth 0.
- Nobody runs the Dinner Rush: raise `MYSTERY_RUNS` from 3.5 to 5.
- Nobody spins: lower the `Machines` costs before touching odds.
- Dinner Rush speeds up too much or too little: `RUSH_SPEEDUP` and `RUSH_MAX_SPEED`.
- Waiting moments are too rare or too generous: `MOMENT_GAP`, `Moments` and `TimerGrades`.
- Social and collection bonuses: `SURGE_*`, `FRIEND_BONUS`, `BOOK_BONUS` and `SECRET_CHANCE`.
- Daily rewards: `DailyRewards`, as shares of one full Dinner Rush.
- Keep `INSPECTOR_PICKINESS` at about 1.5; much higher and Seasoning does nothing at 0, 1, 3 and 6 rebirths.
- Late rebirths drag: lower the later `Density` values. Do not raise microwave multipliers.

## Where things are

| Path | What |
|---|---|
| `src/shared/Config.luau` | every number, formula and map position |
| `src/shared/Models/` | microwaves, kitchen themes, food, buddies and decor (made with Codex), and secret dinners |
| `src/shared/Posters.luau` | the motivational posters: words, picture and colours. The first eight hang in the kitchens |
| `assets/images/` | source art (made with Codex); run `npm run images` in `tools/` after changing it |
| `src/server/` | rules, map, saves, spins, leaderboard, analytics |
| `src/server/Libs/ProfileStore.luau` | third-party save library by loleris (MAD STUDIO) |
| `src/client/` | HUD, menus, waiting moments, microwaves, customers, buddies, explosions |
| `tests/run-playtest.ps1` | plays the whole loop, and everything around it, in two Studio windows at once with short timers (`-Parts loop` or `-Parts extras` for one) |

## Sound

- Music: six bossa nova tracks by APMOfficial, from the library Roblox licenses for any experience. Change the list or volume in `src/client/Music.luau`. Players switch it on or off with the MUSIC button, and the choice is saved.
- Microwave (door, keypad, hum, sizzle, popping, ding, done beeps) and Overload: ProSoundEffects, listed with volumes in `src/client/Sounds.luau`.
- Footsteps: "Foot Stomp 1-7" by ProSoundEffects, same kind of licence. Volume and pitch per floor type are in `src/client/Footsteps.luau`.
