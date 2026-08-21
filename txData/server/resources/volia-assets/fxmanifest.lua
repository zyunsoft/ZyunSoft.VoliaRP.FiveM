fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Статичні стрімінгові асети Volia RP'
version '0.1.0'

files {
    'stream/**/*.ytyp'
}

data_file 'DLC_ITYP_REQUEST' 'stream/**/*.ytyp'

-- Цей ресурс запускається разом із сервером і не перезапускається разом
-- із gameplay/UI логікою. Так активні YMAP, моделі й texture replacement
-- не вивантажуються під час hot-restart volia або volia-render.
this_is_a_map 'yes'
