# EFT Trader System – Loyalty, Tasks & Trading

Escape from Tarkov–style trader system for FiveM. NPC traders, loyalty tiers, tasks, barter, insurance, repair. Dark EFT UI.

**GULAG CREATIONS**

---

## Requirements

- **Framework:** QBCore or ESX
- **Database:** oxmysql
- **Items:** Uses your framework item list (e.g. QB `shared/items.lua`). All trader items must exist there.

---

## Installation

1. Put the `gulag_ttraders` folder in your server’s `resources/[scripts]` (or `resources`).
2. In **server.cfg**, add:
   ```cfg
   ensure gulag_ttraders
   ```
3. Run the SQL file **once** in your database (same DB as oxmysql):
   - File: **`sql/gulag_ttraders.sql`**
   - Creates: `player_traders`, `player_active_tasks`
4. Start or restart the resource:
   - Restart server, or  
   - In server console: `ensure gulag_ttraders`

---

## Configuration

| File | Purpose |
|------|--------|
| **config.lua** | Framework, UseTarget (qb-target/ox_target), SpawnTraderPeds, ItemImagePath, DiscordWebhook, TraderSettings, LoyaltyPriceModifiers, QuestSettings, Tips |
| **shared/traders.lua** | Trader list: name, location, blip, ped model, items, barter deals, loyalty levels, services (insurance, repair, heal) |

**config.lua (main options):**

- `Config.Framework` – `'qb-core'` or `'esx'` (nil = auto)
- `Config.UseTarget` – `true` for qb-target/ox_target, `false` for DrawText + [E]
- `Config.SpawnTraderPeds` – `true` to spawn NPCs at trader locations
- `Config.ItemImagePath` – `nil` = auto (qb-inventory/core_inventory), or set path with `%s` for item name
- `Config.DiscordWebhook` – URL for buy/sell/quest logs, or empty/nil to disable

**shared/traders.lua:**  
Edit trader IDs, locations, models, `defaultItems`, `barterItems`, `loyaltyLevels`, and `services` per trader.

---

## Features

- **Traders** – Prapor, Therapist, Fence (or your own in `shared/traders.lua`): locations, peds, blips
- **Trading** – Buy/sell for cash; prices scale with loyalty (higher loyalty = better prices)
- **Loyalty** – Four tiers; reputation from buying, selling, and completing tasks
- **Tasks** – Per-trader quests with turn-in and rewards
- **Barter** – Deals that require items instead of (or with) cash
- **Services** – Insurance, repair, heal (per trader config)
- **UI** – EFT-style menu, contacts, loyalty bar, item grid, stash, tips
- **Interaction** – DrawText “Press [E]” or qb-target/ox_target

---

## Credits

**GULAG CREATIONS**
