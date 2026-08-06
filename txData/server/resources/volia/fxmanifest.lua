fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Volia RP'
version '0.1.0'

dependencies {
    'bob74_ipl',
	'mnr_cayo',
    'volia-textures'
}

client_scripts {
    'client/**/*.lua'
}
server_scripts {
    'server/**/*.lua'
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'

files {
    'ui/index.html',
    'ui/assets/*'
}
