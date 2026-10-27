local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
e.Volia.UI={send=function(message) r.sent[#r.sent+1]=message end}
r.load('shared/core/cooldowns.lua')
r.load('client/core/cooldowns.lua')
local cooldowns=e.Volia.Cooldowns
assert(cooldowns.tryAction('inventory:use',5000))
assert(not cooldowns.tryAction('inventory:use',5000))
assert(#r.sent==1 and r.sent[1].type=='ui:notification' and r.sent[1].payload.type=='warning')
assert(not cooldowns.tryAction('inventory:use',5000) and #r.sent==1, 'Повторні дії не спамлять тостами')
cooldowns.notifyBlocked(); assert(#r.sent==1, 'Відмова сервера використовує той самий захист')
r.advance(1500); cooldowns.notifyBlocked(); assert(#r.sent==2)
assert(cooldowns.try('another:action',1000) and #r.sent==2, 'Тиха перевірка не показує повідомлення')
print('Успішно: спільний тост затримки та обмеження повторних сповіщень')
