local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local chatContract=assert(loadfile(os.getenv('VOLIA_TEST_CHAT_TYPES')))()
e.LoadResourceFile=function(_,path) return path=='shared/player/chat-message-types.json' and 'chat-contract' or 'fixture' end
e.json={decode=function(source) if source=='chat-contract' then return chatContract end return {} end}
r.load('shared/player/chat-contract.lua')
r.load('client/features/player/chat.lua')

local calls={}
for _,call in ipairs(r.callbacks) do calls[#calls+1]=call end
assert(r.callbacks['chat-rollback'] and r.callbacks['chat-send'] and r.callbacks['chat-context'],
	'Клієнт реєструє операції чату через централізований UI-транспорт')

r.emit(chatContract.serverSession.event,65535,'character-1','session-1')
local message={
	messageId='session-1:1',sequence=1,serverTime='12:00:00',type='ic',text='Текст',
	author={playerId=1,displayName='Персонаж'},metadata={},canRollback=true,
	rollbackRemainingMs=60000,rollbackStatus='active',
}
r.emit(chatContract.messageEvent,65535,{recipientCharacterId='character-1',serverSessionId='session-1',message=message})
assert(r.sent[#r.sent].type=='chat:message','Канонічне повідомлення надходить через NUI-механізм')

local sentBefore=#r.sent
local event={messageId=message.messageId,status='rolledBack',rolledBackAt=1900000000000,serverSessionId='session-1'}
r.emit(chatContract.rollback.event,1,event)
assert(#r.sent==sentBefore,'Клієнт відхиляє локально підроблену подію відкату')
r.emit(chatContract.rollback.event,65535,{messageId=message.messageId,status='rolledBack',rolledBackAt=event.rolledBackAt,serverSessionId='old-session'})
assert(#r.sent==sentBefore,'Клієнт ігнорує події попередньої серверної сесії')
r.emit(chatContract.rollback.event,65535,event)
assert(#r.sent==sentBefore+1 and r.sent[#r.sent].type=='chat:message-rolled-back',
	'Серверна подія з дійсним контрактом надходить до UI')
assert(r.sent[#r.sent].payload.messageId==message.messageId and r.sent[#r.sent].payload.text==nil,
	'Клієнт передає до UI тільки мінімальні дані відкату')

print('УСПІХ: контракт операції, серверне джерело події, перевірка сесії та централізована доставка до NUI')
