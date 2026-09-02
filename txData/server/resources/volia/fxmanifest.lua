fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Volia RP'
version '0.1.0'

dependencies {
	'volia-assets',
	'bob74_ipl',
	'cayo-perico-ultimate',
	'screencapture'
}

shared_scripts {
	'shared/**/*.lua',
}

client_scripts {
	'client/**/*.lua',
}

server_scripts {
	'server/**/*.lua',
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'

loadscreen 'ui/loading/index.html'
-- loadscreen_manual_shutdown 'yes'

files {
	'ui/index.html',
	'ui/assets/*',
	'ui/loading/*'
}
