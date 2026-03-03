-- GULAG CREATIONS - gulag_ttraders
-- Run this in your server database (same DB as your framework / oxmysql)
-- Active tasks and item amounts are saved here until the task is completed.

-- Player trader progress (loyalty, rep, spent, completed tasks)
CREATE TABLE IF NOT EXISTS `player_traders` (
    `citizenid` VARCHAR(64) NOT NULL,
    `trader_name` VARCHAR(64) NOT NULL,
    `loyalty_level` INT NOT NULL DEFAULT 1,
    `reputation` DECIMAL(10,4) NOT NULL DEFAULT 0,
    `total_spent` INT NOT NULL DEFAULT 0,
    `total_sold` INT NOT NULL DEFAULT 0,
    `unlocked_quests` TEXT NULL,
    `completed_quests` TEXT NULL,
    PRIMARY KEY (`citizenid`, `trader_name`)
);

-- Active tasks (started, not yet done – survives server & resource restart; item amounts in required_items)
CREATE TABLE IF NOT EXISTS `player_active_tasks` (
    `citizenid` VARCHAR(64) NOT NULL,
    `trader_name` VARCHAR(64) NOT NULL,
    `quest_id` VARCHAR(128) NOT NULL,
    `required_items` TEXT NULL COMMENT 'JSON: item names and amounts to turn in',
    `started_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`, `trader_name`, `quest_id`)
);

-- Optional: add columns if player_traders already existed without them (ignore error if columns exist)
-- ALTER TABLE `player_traders` ADD COLUMN `unlocked_quests` TEXT NULL;
-- ALTER TABLE `player_traders` ADD COLUMN `completed_quests` TEXT NULL;
