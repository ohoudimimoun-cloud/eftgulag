fx_version 'cerulean'
game 'gta5'

author 'GULAG CREATIONS'
description 'EFT Trader System – Loyalty, Tasks & Trading | Escape from Tarkov style traders for FiveM'
version '1.0.0'

lua54 'yes'

-- Tebex/CFX Escrow: only these files are delivered unencrypted. All other scripts and HTML are protected.
escrow_ignore {
    'config.lua',
    'shared/traders.lua',
    'sql/gulag_ttraders.sql',
    'README.md',
    'fxmanifest.lua'
}

shared_scripts {
    'config.lua',
    'shared/framework.lua',
    'shared/traders.lua'
}

client_scripts {
    'client/main.lua',
    'client/functions.lua',
    'client/trader_peds.lua',
    'client/trader_interaction.lua',
    'client/trader_nui.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/trader_core.lua',
    'server/trader_quests.lua',
    'server/trader_services.lua',
    'server/trader_stock.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/images/traders/therapist.png',
    'html/images/traders/prapor.png',
    'html/images/traders/fence.png'
}

dependencies {
    'oxmysql'
}
