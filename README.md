# Diamond Butcher Job

A config-driven butcher job for FiveM. Hunt animals, process the meat and sell it to the butcher.

**Version:** 1.1.0

## Features

- Built-in cow farm, chicken farm and deer hunting grounds
- Beef and chicken processing lines
- Sell everything at once, or choose an item and quantity
- Server checks on recipes, station distance, cooldowns and harvesting
- ESX, QBCore or standalone payouts
- `ox_lib`, `core_notify`, `mythic_notify`, ESX or console notifications

## Requirements

- OneSync enabled
- `ox_lib`
- `ox_target`
- `ox_inventory`
- `oxmysql`
- `es_extended` or `qb-core` (optional, standalone pays with the `money` item)

`ars_hunting` is no longer needed.

## Installation

1. Copy the `diamond_butcherjob` folder into your `resources` folder.
2. Copy the images from `install/images` to `ox_inventory/web/images`.
3. Add the entries from `install/ox_inventory.txt` to `ox_inventory/data/items.lua`. Put a comma after the last entry if more items follow it.
4. Add this to `server.cfg`:

```cfg
ensure oxmysql
ensure ox_lib
ensure es_extended   # or qb-core, or remove for standalone
ensure ox_inventory
ensure ox_target
ensure diamond_butcherjob
```

5. Restart the server.

## How to play

### 1. Hunt

Kill an animal with an allowed weapon, hold a knife or machete, then target the carcass and select **Harvest Animal**.

| Zone | Kill with | Reward |
|---|---|---|
| Cow Farm | Knife, machete, bat | 1–3 `raw_meat` |
| Chicken Farm | Knife, machete, bat | 1–2 `raw_chicken` |
| Deer Hunting Grounds | Musket, sniper rifle, knife | 2–4 `raw_meat` |

A kill with the wrong weapon spoils the carcass. This resource does not hand out weapons, so supply them through your shop or another resource.

### 2. Process

Each action uses one input item.

| Step | Input | Output | Yield |
|---|---|---|---|
| Conveyor | `raw_meat` | `processed_meat` | 1–3 |
| Grinder | `processed_meat` | `ground_beef` | 1–3 |
| Pack beef | `ground_beef` | `packed_groundbeef` | 1–3 |
| Pluck | `raw_chicken` | `plucked_chicken` | 1 |
| Gut | `plucked_chicken` | `gutted_chicken` | 1 |
| Chop | `gutted_chicken` | `chopped_chicken` | 1 |
| Pack chicken | `chopped_chicken` | `packaged_chicken` | 1–3 |

The conveyor needs a `p_beefsplitter_s` object near the station.

### 3. Sell

Talk to the butcher.

| Item | Price each |
|---|---|
| `processed_meat` | $18 |
| `packed_groundbeef` | $30 |
| `packaged_chicken` | $24 |
| `chopped_chicken` | $16 |

## Configuration

| File | What you can change |
|---|---|
| `config.lua` | Framework, notifications, stations, yields, butcher location, prices |
| `hunting_config.lua` | Zones, animals, weapons, loot, harvest times, respawn |
| `locale.lua` | Most in-game text (some labels are set in the other files) |

Set `Config.Hunting.enabled = false` to turn hunting off and use your own source of raw items.

The chicken farm and deer ground coordinates are placeholders. Check them in game and move them to flat, open ground.

## Commands

| Command | Use |
|---|---|
| `/propfix` | Removes a prop stuck to your character |
| `propfix <id>` | Server console: does the same for another player |

## Troubleshooting

| Problem | Check |
|---|---|
| No animals appear | OneSync is on, `enabled = true`, and you are within 120 m of the zone |
| Animals are missing or fall through the map | Move the zone coordinates to open ground |
| Cannot harvest | Hold a knife or machete and stand next to the carcass |
| Processing does nothing | You are at the station and the recipe matches `config.lua` |
| Item icons are missing | Images are in `ox_inventory/web/images` |

## Changelog

### 1.1.0

- Added built-in hunting
- Fixed an exploit that let players convert arbitrary items
- Fixed fractional selling quantities and the server `/propfix` command
- Item handling now goes through `ox_inventory`
- Removed the hard dependency on `es_extended`

## Credits

Originally created by Snow Morales. Updated by Folle.
