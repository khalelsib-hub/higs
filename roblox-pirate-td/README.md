# Pirate Tower Defense (Roblox)

An anime-style pirate tower defense game with gacha summons and Robux monetization.
All characters are original to this game.

## What's in it

- **Summons:** 50 gems for x1, 450 gems for x10, on the *Grand Tides* banner. There are five rarities (Common → Mythic), featured rate-ups, and pity: Legendary+ is guaranteed within 50 rolls and Mythic within 250. The full drop rates are shown on the summon screen.
- **Crew:** 11 original pirates, each with 3 upgrade levels. Attack types are single target, splash, slow, chain lightning, and buff aura. You equip 4 units (6 with the pass) and can sell spare units for gems.
- **Matches:** 20 waves of Armada Marines, Corsairs, Ironclads, and a Kraken boss every 5 waves. Placing and upgrading towers costs doubloons, which you earn by killing enemies. Clearing a wave earns gems, and winning earns a bonus.
- **Monetization:** 4 gem packs (Developer Products) and 3 game passes: 2x Gems, Lucky Summoner, and +2 Crew Slots.
- **Saving:** DataStores keep gems, units, pity, wins and best wave. A purchase is only confirmed after it saves, so it is never lost or granted twice.

## Project layout

```
src/shared/   Config shared by server and client (units, rarities, banners, waves, products)
src/server/   DataService, MonetizationService, SummonService, GameService, MapBuilder
src/client/   HUD, summon/crew/shop windows, tower placement
```

Balance numbers live in `src/shared`. Change them there:

| File | What to tweak |
|---|---|
| `Units.lua` | Crew stats, costs and upgrades |
| `Rarities.lua` | Drop rates and how many gems a sold unit gives |
| `Banners.lua` | Summon cost, featured units, pity |
| `Waves.lua` / `Enemies.lua` | Difficulty and rewards |
| `GameConfig.lua` | Starting gems and cash, crew slots, path clearance |
| `Products.lua` | Robux product and pass IDs |

## Setup

1. Install [Rojo](https://rojo.space) (the VS Code extension or the CLI) and its Roblox Studio plugin.
2. From this folder, run `rojo serve`. In Studio, open a new Baseplate place, then click **Connect** in the Rojo plugin.
3. In Studio, go to **Game Settings → Security** and turn on **Enable Studio Access to API Services**. Without it, saving is disabled.
4. Press **Play**. A starter island map is built automatically if `Workspace.Map` doesn't exist.

To use your own map, add a Model named `Map` to Workspace containing:
- `Ground`: the Part towers sit on.
- `Waypoints`: a Folder of Parts named `1`, `2`, `3`… that enemies walk along.

## Turning on Robux purchases

1. Publish the place, then open the experience on the Creator Dashboard and go to **Monetization**.
2. Create 4 **Developer Products** for the gem packs and 3 **Passes**.
3. Paste their IDs into `src/shared/Products.lua`. An ID of `0` shows as "Not set up" in the shop.

## Roblox rules for paid summons

Summons that can be bought with Robux count as **paid random items** under Roblox's rules. This game already shows the full drop rates before anyone rolls. Before publishing, also:
- Fill out the **Experience Questionnaire** on the Creator Dashboard and declare paid random items.
- Keep the drop rates on screen accurate. They're generated from the same config the server rolls with, so if you edit `Rarities.lua` or `Banners.lua`, they update automatically.
- Check Roblox's current monetization and paid-random-item policies, because they change over time.

## Ideas for next steps

- Real character models and animations for the crew
- More banners and story maps
- Daily login rewards and quests
- Trading, unit evolution and leaderboards
