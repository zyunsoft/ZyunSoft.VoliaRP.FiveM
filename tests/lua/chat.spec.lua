local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local randomValue=1
e.math=setmetatable({random=function() return randomValue end},{__index=math})

local function encode(value)
	if type(value) ~= 'table' then return type(value)..':'..tostring(value) end
	local keys={}
	for key in pairs(value) do keys[#keys+1]=key end
	table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
	local entries={}
	for _,key in ipairs(keys) do entries[#entries+1]=tostring(key)..'='..encode(value[key]) end
	return '{'..table.concat(entries,';')..'}'
end

local chatContract=assert(loadfile(os.getenv('VOLIA_TEST_CHAT_TYPES')))()
e.LoadResourceFile=function(_,path) return path=='shared/player/chat-message-types.json' and 'chat-contract' or 'fixture' end
e.json={decode=function(source) if source=='chat-contract' then return chatContract end return {} end,encode=encode}
r.load('shared/player/chat-contract.lua')
r.load('shared/player/settings.lua')

local positions={
	[1]={x=0,y=0,z=0},[2]={x=10,y=0,z=0},[3]={x=100,y=0,z=0},[4]={x=1,y=0,z=0},
	[5]={x=1,y=0,z=0},[6]={x=2,y=0,z=0},[7]={x=3,y=0,z=0},
}
local connections={}
for id=1,7 do
	r.players[id]='Player'
	connections[id]={userId='user'..id,characters={{id='char'..id,status=2,firstName=id==1 and 'Тарас' or 'Персонаж',lastName=id==1 and 'Шевченко' or tostring(id),gender=id==7 and 2 or 1}}}
end
e.Volia.ServiceClient={Server={PlayerConnection={get=function(id) return connections[id] end}}}
e.Volia.Player.State={getSelectedCharacterId=function(id) return 'char'..id end}
e.Volia.UI.Screens={get=function(id) return {id=id==5 and 'character-selection' or 'game'} end}
e.GetPlayerPed=function(id) return id end
e.DoesEntityExist=function() return true end
e.GetEntityCoords=function(ped) return positions[ped] end
e.GetPlayerRoutingBucket=function(id) return id==4 and 1 or 0 end
e.exports={volia={fingerprintUiRequest=function(_,fingerprint) return fingerprint end}}
r.load('server/core/ui/requests.lua')

r.load('server/features/player/chat-acquaintance-resolver.lua')
local resolverFactory=e.Volia.Player.ChatAcquaintanceResolverFactory
local stableResolver=resolverFactory(98765)
assert(stableResolver.isAcquainted('a','b')==stableResolver.isAcquainted('b','a'))
assert(stableResolver.isAcquainted('a','b')==stableResolver.isAcquainted('a','b'),'Рішення про знайомство стабільне протягом сесії')
e.Volia.Player.ChatAcquaintanceResolver={isAcquainted=function(_,recipientCharacterId) return recipientCharacterId=='char2' end}
r.load('server/features/player/chat.lua')

local ui=e.Volia.UI.Contracts
local function request(id,name,data,player,skipAdvance)
	if not skipAdvance then r.advance(1000) end
	r.emit(ui.transport.requestEvent,player or 1,{id=id,createdAt=os.time()*1000,name=name,data=data or {}})
end
local function resultFor(id)
	for index=#r.sent,1,-1 do
		local entry=r.sent[index]
		if entry.event==ui.transport.resultEvent and entry.args[1]==id then return entry.args[2] end
	end
end
local contextId='context'
request(contextId,'chat-context')
local context=resultFor(contextId)
assert(context and context.ok and context.characterId=='char1' and context.serverSessionId,'Контекст чату містить лише ідентифікатор персонажа-отримувача та ідентифікатор сесії сервера')
local sharedChatContract=e.Volia.Player.Chat
assert(sharedChatContract.hasOnlyModelFields({type='ic',text='x',characterId='char1',serverSessionId=context.serverSessionId},'request'))
assert(sharedChatContract.hasRequiredModelFields({type='ic',text='x',characterId='char1',serverSessionId=context.serverSessionId},'request'))
assert(not sharedChatContract.hasOnlyModelFields({type='ic',text='x',characterId='char1',serverSessionId=context.serverSessionId,internalName='leak'},'request'))
assert(not sharedChatContract.hasRequiredModelFields({type='ic',text='x'},'request'))
local function send(id,text,kind,player,extra,skipAdvance)
	local data={text=text,type=kind or 'ic',characterId='char'..(player or 1),serverSessionId=context.serverSessionId}
	for key,value in pairs(extra or {}) do data[key]=value end
	request(id,'chat-send',data,player,skipAdvance)
end
local function accepted(id,text,kind)
	send(id,text,kind)
	local result=resultFor(id)
	assert(result and result.ok and result.message,'Успішне надсилання повертає остаточну канонічну модель для отримувача')
	assert(sharedChatContract.hasOnlyModelFields(result,'acknowledgement') and sharedChatContract.hasRequiredModelFields(result,'acknowledgementSuccess'),
		'Успішне підтвердження відповідає моделі спільного контракту')
	return result.message
end

send('first','Привіт!')
local delivered={}
for _,entry in ipairs(r.sent) do
	if entry.event==chatContract.messageEvent then delivered[entry.player]=entry.args[1] end
end
assert(delivered[1] and delivered[2] and not delivered[3] and not delivered[4] and not delivered[5])
assert(delivered[1].message.author.displayName=='Тарас Шевченко' and delivered[2].message.author.displayName=='Тарас Шевченко')
assert(delivered[6].message.author.displayName=='Незнайомець' and delivered[7].message.author.displayName=='Незнайомець')
assert(delivered[6].message.author.firstName==nil and delivered[6].message.author.lastName==nil and delivered[6].message.author.characterId==nil)
assert(delivered[6].requestId==nil and delivered[2].requestId==nil,'Повідомлення іншим гравцям не розкривають ідентифікатор запиту відправника')
assert(resultFor('first').requestId=='first' and resultFor('first').characterId=='char1' and resultFor('first').message.text=='Привіт!')
assert(resultFor('first').message.author.displayName=='Тарас Шевченко')
connections[7].characters[1].firstName='Марія'
connections[7].characters[1].lastName='Квітка'
local beforeFemale=#r.sent
send('female-author','Вітаю','ic',7)
local femaleMessageId=resultFor('female-author').message.messageId
local femaleRecipient
for index=beforeFemale+1,#r.sent do
	local entry=r.sent[index]
	if entry.event==chatContract.messageEvent and entry.player==6 and entry.args[1].message.messageId==femaleMessageId then femaleRecipient=entry.args[1] end
end
assert(femaleRecipient and femaleRecipient.message.author.displayName=='Незнайомка','Для авторки приховується ім’я у відповідній граматичній формі')
local sendsBefore=#r.sent
send('first','Привіт!')
assert(#r.sent==sendsBefore+1 and r.sent[#r.sent].args[2].ok,'Повтор того самого запиту повертає збережений результат без повторної доставки')

send('server-only','заборонено','system')
assert(resultFor('server-only').ok==false,'Запит гравця не може надсилати типи, доступні лише серверу')
send('stale-session','не повторювати','ic',1,{serverSessionId='old-server-session'})
assert(resultFor('stale-session').unknown==true,'Запит зі застарілої сесії позначається як невідомий і не надсилається повторно')
send('stale-character','не змінювати персонажа','ic',1,{characterId='char2'})
assert(resultFor('stale-character').unknown==true,'Запит попереднього персонажа не потрапляє в контекст поточного персонажа')
send('invalid-id','невалідний','ic',1)
request('invalid id','chat-send',{text='x',type='ic',characterId='char1',serverSessionId=context.serverSessionId})
assert(resultFor('invalid id').ok==false,'Некоректні ідентифікатори запитів відхиляються на межі сервера')
send('bad-control','hello\0world')
assert(resultFor('bad-control').ok==false)
send('bad-length',string.rep('а',chatContract.limits.maximumLength+1))
assert(resultFor('bad-length').ok==false)
send('bad-utf8',string.char(255))
assert(resultFor('bad-utf8').ok==false)

local me=accepted('format-me','  Відкриває двері  ','me')
assert(me.text=='відкриває двері.' and me.sequence>0 and me.messageId and me.serverTime:match('^%d%d:%d%d:%d%d$'))
assert(me.author.displayName=='Тарас Шевченко' and me.author.playerId==1)
local eventAuthor
for _,entry in ipairs(r.sent) do
	if entry.event==chatContract.messageEvent and entry.player==1 and entry.args[1].message.messageId==me.messageId then eventAuthor=entry.args[1] end
end
assert(eventAuthor and eventAuthor.requestId=='format-me' and eventAuthor.message.text==me.text,
	('Підтвердження автору не збігається: %s / %s / %s'):format(tostring(eventAuthor and eventAuthor.requestId), tostring(eventAuthor and eventAuthor.message.text), me.text))
local doMessage=accepted('format-do','  🚪? двері відкриті!?  ','do')
assert(doMessage.text=='🚪? Двері відкриті!?')
local tryMessage=accepted('format-try','  ПІДНІМАЄ предмет…  ','try')
assert(tryMessage.text=='пІДНІМАЄ предмет…' and (tryMessage.metadata.result=='success' or tryMessage.metadata.result=='failure'))
local ooc=accepted('format-ooc','  Як СПРАВИ?  ','ooc')
assert(ooc.text=='Як СПРАВИ?')
local formatter=e.Volia.Player.Chat.formatText
local meType=e.Volia.Player.Chat.types.me
local once=formatter(meType,'  ҐАНОК!  ')
assert(once=='ґАНОК!' and formatter(meType,once)==once,'Зміна регістру Unicode є ідемпотентною')
assert(formatter(meType,'ԱԲԳ')=='աԲԳ.' and formatter(e.Volia.Player.Chat.types['do'],'աբԳ')=='ԱբԳ.')
assert(formatter(meType,'\194\160!? двері\194\160')=='!? двері.')
assert(formatter(meType,'Відкриває двері.”')=='відкриває двері.”')
assert(formatter(meType,'відкриває двері?!')=='відкриває двері?!')
send('formatted-too-long',string.rep('а',chatContract.limits.maximumLength),'me')
assert(resultFor('formatted-too-long').ok==false,'Максимальна довжина перевіряється після форматування на сервері')
local maxIc=accepted('maximum-ic',string.rep('а',chatContract.limits.maximumLength),'ic')
assert(utf8.len(maxIc.text)==chatContract.limits.maximumLength)

local successCount=0
for _,entry in ipairs(r.sent) do
	if entry.event==chatContract.messageEvent and entry.args[1].message.type=='try' then successCount=successCount+1 end
end
send('format-try','  ПІДНІМАЄ предмет…  ','try')
local replayCount=0
for _,entry in ipairs(r.sent) do
	if entry.event==chatContract.messageEvent and entry.args[1].message.type=='try' then replayCount=replayCount+1 end
end
assert(replayCount==successCount,'Повтор завершеного запиту TRY не змінює результат і не доставляє повідомлення вдруге')
randomValue=100
local failure=accepted('try-failure','відмикає замок','try')
assert(failure.metadata.result=='failure','Результат TRY визначається серверним правилом із каталогу типів')
request('not-playing','chat-send',{text='x',type='ic',characterId='char5',serverSessionId=context.serverSessionId},5)
assert(resultFor('not-playing').ok==false)
for i=1,5 do send('burst'..i,'text',nil,nil,nil,true) end
assert(resultFor('burst5').ok==false,'Обмеження частоти надсилання централізовано застосовується на сервері')
print('УСПІХ: спільний контракт чату, перевірка дозволених типів, визначення знайомства, приватність імені, конверти отримувачам, контекст персонажа, ідемпотентність у межах сесії, форматування Unicode, ізоляція за радіусом і виміром, обмеження частоти')
