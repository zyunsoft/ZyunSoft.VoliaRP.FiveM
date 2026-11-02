local Runtime = dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local visible,screen,yaw=false,'game',0
local reads,alpha=0,180
local compassEnabled=true
e.Volia.Player.Settings={get=function()return compassEnabled end,ChangedEvent='settings-changed'}
e.Volia.UI={Contracts={hud={compass={enabled=true}}},isScreenActive=function(id) return screen==id end,
	isGameplayHudVisible=function() return visible end,send=function(message) r.sent[#r.sent+1]=message end}
e.GetGameplayCamRot=function(order) assert(order==2);reads=reads+1;return {z=yaw} end
e.GetNorthRadarBlip=function() return 10 end
e.GetBlipAlpha=function() return alpha end
e.SetBlipAlpha=function(blip,value) assert(blip==10);alpha=value end
e.DoesBlipExist=function() return true end
r.load('client/features/player/compass.lua')
r.emit('volia:ui:ready',0);r.advance(100)
assert(reads==0, 'Прихований HUD не читає камеру')
visible=true;r.emit('volia:ui:gameplay-hud-visible',0,true);r.advance(1)
assert(r.sent[1].type=='ui:compass' and r.sent[1].payload.heading==0 and alpha==0)
r.advance(100);assert(#r.sent==1, 'Незмінний напрямок не надсилається повторно')
for _,sample in ipairs({{yaw=-90,heading=90},{yaw=-180,heading=180},{yaw=90,heading=270},{yaw=1,heading=359},{yaw=0,heading=0}}) do
	yaw=sample.yaw;r.advance(34);assert(r.sent[#r.sent].payload.heading==sample.heading)
end
r.emit('volia:ui:ready',0);r.emit('volia:ui:gameplay-hud-visible',0,true)
local before=reads;r.advance(100);assert(reads-before<=4,'Повторні події не створюють другого циклу')
visible=false;r.emit('volia:ui:gameplay-hud-visible',0,false);r.advance(34)
before=reads;r.advance(100);assert(reads==before and alpha==180, 'Пауза очищає цикл і повертає північ радара')
visible=true;screen='photo-studio';r.emit('volia:ui:gameplay-hud-visible',0,true);r.advance(34)
assert(reads==before, 'Повноекранні сторінки не запускають камеру')
screen='game';r.emit('volia:ui:screen:applied',0);r.advance(34)
compassEnabled=false;r.emit('settings-changed',0);r.advance(34);before=reads;r.advance(100)
assert(reads==before and alpha==180,'Hidden compass stops sampling and restores the radar north marker')
compassEnabled=true;r.emit('settings-changed',0);r.advance(34);assert(reads>before)
r.emit('onClientResourceStop',0,'volia');before=reads;r.advance(100)
assert(reads==before and alpha==180)
local off=Runtime.new();off.env.Volia.Player.Settings=e.Volia.Player.Settings;off.env.Volia.UI={Contracts={hud={compass={enabled=false}}}}
off.load('client/features/player/compass.lua');off.emit('volia:ui:ready',0);off.advance(100)
assert(#off.sent==0, 'Централізована заглушка вимикає джерело')
print('Успішно: локальний компас, напрямки, незмінний стан, пауза, екрани, єдиний цикл та відновлення радара')
