Config = {}

Config.Framework = 'esx'
Config.FrameworkResource = nil
Config.FrameworkExport = nil
Config.UseTarget = false
Config.SpawnTraderPeds = true
Config.TraderPedIdleAnim = { dict = 'amb@world_human_stand_impatient@idle_a', name = 'idle_a' }
Config.ItemImagePath = nil
Config.Database = 'oxmysql'
Config.DiscordWebhook = 'https://discord.com/api/webhooks'

Config.TraderSettings = {
    RestockInterval = 3600,
    InsuranceRate = 0.05,
    RepairRate = 0.02,
    MaxInsuranceTime = 72,
    UseGlobalStock = true,
    UseDynamicPricing = true,
    DebugMode = false,
    ReputationPerPurchase = 0.001,
    ReputationPerSale = 0.0005
}

Config.Notifications = {
    Position = 'top-right',
    Duration = 5000
}

Config.LoyaltyColors = {
    [1] = '#8B8B8B',
    [2] = '#4CAF50',
    [3] = '#2196F3',
    [4] = '#FF9800'
}

Config.LoyaltyPriceModifiers = {
    buyMultiplier = { [1] = 1.00, [2] = 0.92, [3] = 0.85, [4] = 0.78 },
    sellMultiplier = { [1] = 1.00, [2] = 1.08, [3] = 1.15, [4] = 1.22 }
}

Config.QuestSettings = {
    MaxActiveQuests = 5,
    QuestCooldown = 300,
    AutoSaveProgress = true
}

Config.CurrencyRates = {
    dollars_to_cash = 1.0,
    euros_to_cash = 1.1,
    roubles_to_cash = 0.013
}

Config.Tips = {
    'Higher loyalty unlocks better prices and more items.',
    'Complete tasks to gain reputation and level up loyalty.',
    'Selling to traders increases attitude; buying counts toward loyalty spend.',
    'Spending money at a trader counts toward the next loyalty level.',
    'Fence buys everything but pays less; good for dumping unwanted gear.',
    'Stock restocks over time – check back later if an item is out.',
    'Use the filter to quickly find items in the list.',
    'Barter deals can be cheaper than cash if you have the required items.',
    'Insurance and repair services are available from some traders.',
}
