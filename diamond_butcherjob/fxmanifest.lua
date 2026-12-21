fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Folle'
description 'Diamond Butcher Job Script'
version '1.1.0'

-- ox_lib init (required for vec3/lib.progressBar)
shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'hunting_config.lua',
    'locale.lua',
}

-- your files live in subfolders, so point to them explicitly
client_scripts {
    'client/client.lua',
    'client/hunting.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/server.lua',
    'server/hunting.lua'
}

-- make sure these start before/with your resource
dependencies {
    'ox_lib',
    'ox_target',
    'ox_inventory',
    '/onesync'
}
