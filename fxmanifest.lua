fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

author 'Voyage'
description 'Скрипт для тестирования одежды из базы данных NPC'

shared_scripts {
    'componentCategories.lua',
    'drawables.lua',
    'categorizedComponents.lua',
    'palettes.lua',
    'tints.lua',
}

client_scripts {
    'client.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}


