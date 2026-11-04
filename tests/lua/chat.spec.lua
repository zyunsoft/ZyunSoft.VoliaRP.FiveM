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
r.load('shared/core/cooldowns.lua')
r.load('server/core/cooldowns.lua')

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
r.load('server/core/player/identity.lua')
r.load('server/core/player/action-feedback.lua')
r.load('server/core/player/context.lua');r.load('server/features/player/chat.lua')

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
local chat=e.Volia.Player.Chat
local beforeTrusted=#r.sent
assert(chat.publishAction(1, 'try', 'спробував завести двигун', 'failure'))
local trusted, trustedEnvelope
for i=beforeTrusted+1,#r.sent do
	local entry=r.sent[i]
	if entry.event==chatContract.messageEvent and entry.player==1 then trustedEnvelope=entry.args[1]; trusted=trustedEnvelope.message end
end
assert(trusted and trusted.type=='try' and trusted.metadata.result=='failure', 'Довірений TRY зберігає серверний результат політики')
assert(trustedEnvelope.requestId == nil, 'Серверна дія не підтверджує сторонній запит чату')
assert(trusted.canRollback == false, 'Серверне повідомлення не можна відкочувати')
assert(not chat.publishAction(1, 'try', 'тест', 'other'))
local beforeMe=#r.sent
assert(chat.publishAction(1, 'me', 'перевірив двигун'))
local trustedMe, trustedMeKnown, trustedMeUnknown
for i=beforeMe+1,#r.sent do
	local entry=r.sent[i]
	if entry.event==chatContract.messageEvent and entry.player==1 then trustedMe=entry.args[1].message end
	if entry.event==chatContract.messageEvent and entry.player==2 then trustedMeKnown=entry.args[1].message end
	if entry.event==chatContract.messageEvent and entry.player==6 then trustedMeUnknown=entry.args[1].message end
end
assert(trustedMe and trustedMe.canRollback == false, 'Серверне ME не можна відкочувати')
assert(trustedMeKnown and trustedMeKnown.author.displayName=='Тарас Шевченко'
	and trustedMeUnknown and trustedMeUnknown.author.displayName=='Незнайомець',
	'Автоматичні серверні дії персоналізуються для кожного отримувача через спільний чат')
local beforeDo=#r.sent
assert(chat.publishAction(1,'do','Пасок утримує персонажа в сидінні.'))
local trustedDo
for index=beforeDo+1,#r.sent do
 local entry=r.sent[index]
 if entry.event==chatContract.messageEvent and entry.player==1 then trustedDo=entry.args[1].message end
end
assert(trustedDo and trustedDo.type=='do' and not trustedDo.canRollback,'Server DO uses normal chat delivery without player rollback')
assert(not chat.publishAction(1,'do','тест','failure'),'Only TRY accepts an outcome')
local actionId = {source='vehicle', id='operation:123'}
assert(chat.publishAction(1, 'me', 'штовхає автомобіль', nil, actionId))
local afterAction=#r.sent
assert(chat.publishAction(1, 'me', 'штовхає автомобіль', nil, actionId) and #r.sent==afterAction,
	'Повтор серверної дії не створює дубльоване повідомлення')
assert(not chat.publishAction(1, 'me', 'інша дія', nil, actionId) and #r.sent==afterAction,
	'Повторне використання ідентифікатора з іншим текстом відхиляється')
assert(not chat.publishAction(1, 'me', 'дія', nil, {source='vehicle'}), 'Некоректна серверна ідентичність відхиляється')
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
assert(delivered[1].message.canRollback==true and delivered[1].message.rollbackStatus=='active'
	and delivered[1].message.rollbackRemainingMs<=chatContract.rollback.windowSeconds*1000
	and delivered[1].message.rollbackRemainingMs>=0,'Автор отримує серверний залишок часу відкату')
assert(delivered[2].message.canRollback==false,'Отримувач не отримує кнопку відкату чужого повідомлення')
assert(delivered[1].message.author.displayName=='Тарас Шевченко' and delivered[2].message.author.displayName=='Тарас Шевченко')
assert(delivered[6].message.author.displayName=='Незнайомець' and delivered[7].message.author.displayName=='Незнайомець')
assert(delivered[6].message.author.firstName==nil and delivered[6].message.author.lastName==nil and delivered[6].message.author.characterId==nil)
assert(delivered[6].requestId==nil and delivered[2].requestId==nil,'Повідомлення іншим гравцям не розкривають ідентифікатор запиту відправника')
assert(resultFor('first').requestId=='first' and resultFor('first').characterId=='char1' and resultFor('first').message.text=='Привіт!')
assert(resultFor('first').message.author.displayName=='Тарас Шевченко')
local firstMessageId=resultFor('first').message.messageId
local function rollbackEventCount()
	local count=0
	for _,entry in ipairs(r.sent) do
		if entry.event==chatContract.rollback.event then count=count+1 end
	end
	return count
end
local function rollback(id,messageId,player,extra)
	local data={messageId=messageId,characterId='char'..(player or 1),serverSessionId=context.serverSessionId}
	for key,value in pairs(extra or {}) do data[key]=value end
	request(id,chatContract.rollback.operation,data,player)
	return resultFor(id)
end
local rejectedSystemRollback=rollback('rollback-system-action',trusted.messageId,1)
assert(rejectedSystemRollback and not rejectedSystemRollback.ok, 'Сервер відхиляє відкат серверної дії')
assert(not rollback('rollback-system-me',trustedMe.messageId,1).ok, 'Сервер відхиляє відкат серверного ME')
local broadcastsBeforeUnauthorized=rollbackEventCount()
local stolen=rollback('rollback-stolen',firstMessageId,2)
assert(stolen and stolen.ok==false and stolen.error:find('власне'), 'Сервер відхиляє спробу іншого персонажа відкотити повідомлення')
assert(rollbackEventCount()==broadcastsBeforeUnauthorized,'Невдалий відкат не надсилає глобальну подію')
local rollbackSuccess=rollback('rollback-first',firstMessageId,1)
assert(rollbackSuccess and rollbackSuccess.ok and rollbackSuccess.messageId==firstMessageId and rollbackSuccess.rolledBackAt,
	'Автор отримує підтвердження фактичного відкату')
assert(rollbackEventCount()==broadcastsBeforeUnauthorized+1,'Успішний відкат надсилається глобально, не зважаючи на відстань або routing bucket')
local rollbackPayload
for _,entry in ipairs(r.sent) do
	if entry.event==chatContract.rollback.event then rollbackPayload=entry.args[1] end
end
assert(rollbackPayload and rollbackPayload.messageId==firstMessageId and rollbackPayload.status=='rolledBack'
	and rollbackPayload.serverSessionId==context.serverSessionId and rollbackPayload.rolledBackAt==rollbackSuccess.rolledBackAt)
assert(sharedChatContract.hasOnlyModelFields(rollbackPayload,'rollbackEvent') and sharedChatContract.hasRequiredModelFields(rollbackPayload,'rollbackEvent'))
assert(rollbackPayload.text==nil and rollbackPayload.author==nil and rollbackPayload.recipientCharacterId==nil,
	'Глобальна подія містить лише ID, стан, час і серверну сесію')
local duplicateBroadcasts=rollbackEventCount()
local repeated=rollback('rollback-first',firstMessageId,1)
assert(repeated.ok and rollbackEventCount()==duplicateBroadcasts,'Повтор того самого requestId отримує кешовану відповідь без повторної розсилки')
local alreadyRolledBack=rollback('rollback-first-new-id',firstMessageId,1)
assert(alreadyRolledBack.ok==false and rollbackEventCount()==duplicateBroadcasts,'Новий запит для вже відкоченого повідомлення не створює повторну подію')
local canRollbackIc=sharedChatContract.types.ic.allowRollback
sharedChatContract.types.ic.allowRollback=false
local disabledRollbackMessage=accepted('rollback-disabled-type','Без відкату','ic')
sharedChatContract.types.ic.allowRollback=canRollbackIc
assert(disabledRollbackMessage.canRollback==false,'Конфігурація може заборонити відкат окремому типу')
local disabledResult=rollback('rollback-disabled-type-request',disabledRollbackMessage.messageId,1)
assert(disabledResult.ok==false and disabledResult.error:find('заборонено'),'Сервер окремо перевіряє конфігурацію типу')
local originalDeliveryPolicy=sharedChatContract.types.ic.rollbackDelivery
sharedChatContract.types.ic.rollbackDelivery='recipients'
local recipientsOnlyMessage=accepted('rollback-recipient-policy','Приватний тип','ic')
sharedChatContract.types.ic.rollbackDelivery=originalDeliveryPolicy
local eventStart=#r.sent
local recipientsOnlyResult=rollback('rollback-recipient-policy-request',recipientsOnlyMessage.messageId,1)
assert(recipientsOnlyResult.ok,'Альтернативна політика відкату завершується через ту саму серверну операцію')
local eventTargets={}
for index=eventStart+1,#r.sent do
	local entry=r.sent[index]
	if entry.event==chatContract.rollback.event then eventTargets[entry.player]=true end
end
assert(eventTargets[1] and eventTargets[2] and not eventTargets[-1] and not eventTargets[3] and not eventTargets[4],
	'Політика recipients надсилає зміну лише початковим отримувачам, які досі в тому самому персонажі')
local expiringMessage=accepted('rollback-expiring','Часове повідомлення','ic')
r.advance(chatContract.rollback.windowSeconds*1000+1)
local expired=rollback('rollback-expired',''..expiringMessage.messageId,1)
assert(expired.ok==false and expired.error:find('минув'),'Після 60 секунд сервер відхиляє відкат за авторитетним таймером')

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
local beforeNotice=#r.sent
assert(e.Volia.Player.Chat.notice(1,'Каталог збережено.','Оператор'))
assert(#r.sent==beforeNotice+2 and r.sent[beforeNotice+1].event==e.Volia.Player.Chat.Contract.serverSession.event,'Context is confirmed before a personal notice')
local notice=r.sent[#r.sent]
assert(notice.player==1 and notice.args[1].message.type=='system' and notice.args[1].message.author.displayName=='Оператор')
assert(notice.args[1].message.canRollback==false and notice.args[1].recipientCharacterId=='char1')
assert(sharedChatContract.hasOnlyModelFields(notice.args[1],'recipientEnvelope') and sharedChatContract.hasRequiredModelFields(notice.args[1].message,'recipientMessage'))
assert(notice.args[1].message.automatic==nil,'Ordinary service notices remain visible')
assert(chat.notice(1,'Ви в зеленій зоні.','Зони',false,{automatic=true}))
local automaticNotice=r.sent[#r.sent].args[1].message
assert(automaticNotice.type=='system' and automaticNotice.automatic==true,
	'Only explicitly tagged HUD notices share the automatic-message filter')
print('PASS: centralized personal system notices use the normal chat envelope and cannot be rolled back')

assert(context.author.playerId==1 and context.author.displayName=='Тарас Шевченко')
assert(chat.notice(1,'Фотостудію відкрито.','Оператор',true))
local personal=r.sent[#r.sent].args[1].message
assert(personal.author.playerId==1 and personal.author.displayName=='Тарас Шевченко' and not personal.canRollback,'Personal actions reuse canonical own identity, system sources remain supported')


assert(not sharedChatContract.hasOnlyModelFields({text='x',type='me',automatic=true},'request'),
 'A player request cannot forge the automatic RP marker')

-- All automatic RP is delivered and tagged for display; private feedback follows recipient preference.
connections[1].settings={chatServerRoleplayEnabled=false}
connections[2].settings={chatServerRoleplayEnabled=true}
connections[6].settings={chatServerRoleplayEnabled=false}
local function deliveriesSince(start,event,player)
 local found={}
 for i=start+1,#r.sent do
  local value=r.sent[i]
  if value.event==event and (player==nil or value.player==player)then found[#found+1]=value end
 end
 return found
end
local feedbackEvent=e.Volia.UI.Contracts.actionFeedback.event
local start=#r.sent
assert(chat.publishAction(1,'me','оглядає транспорт.',nil,{source='test',id='hidden-me'}))
assert(#deliveriesSince(start,chatContract.messageEvent,1)==1)
assert(#deliveriesSince(start,chatContract.messageEvent,6)==1)
assert(#deliveriesSince(start,chatContract.messageEvent,2)==1)
assert(#deliveriesSince(start,feedbackEvent)==0,'Hidden successful RP does not create meaningless toasts')
assert(deliveriesSince(start,chatContract.messageEvent,1)[1].args[1].message.automatic==true,
 'Automatic origin is marked by the server and preserved even for recipients hiding RP')

for _,kind in ipairs({'me','do','try'})do
 start=#r.sent
 local manual=accepted('hidden-manual-'..kind,'відігровка гравця',kind)
 assert(manual and #deliveriesSince(start,chatContract.messageEvent,1)==1
  and #deliveriesSince(start,chatContract.messageEvent,6)==1,
  'Recipient settings never hide player-written RP')
 assert(manual.automatic==nil,'Players cannot label their messages as automatic')
end

r.load('shared/player/vehicle.lua')
r.load('shared/player/vehicle-presentation.lua')
r.load('server/features/vehicle/chat.lua')
start=#r.sent
assert(e.Volia.Vehicle.publishAttempt(1,'enter',connections[1].characters[1],{class=0,type='automobile'},false,nil,'hidden-entry',{seat=-1,locked=true}))
local feedback=deliveriesSince(start,feedbackEvent)
assert(#feedback==1 and feedback[1].player==1,'Only the executor gets one private failure, never nearby observers')
assert(feedback[1].args[1].type=='error' and feedback[1].args[1].message:find('замкнені',1,true),'Toast carries the actual reason from the terminal outcome')
assert(#deliveriesSince(start,chatContract.messageEvent,1)==2 and #deliveriesSince(start,chatContract.messageEvent,6)==2,'Hidden RP remains available in full history')
assert(#deliveriesSince(start,chatContract.messageEvent,2)==2,'Enabled observers still see TRY and DO')
local after=#r.sent
assert(e.Volia.Vehicle.publishAttempt(1,'enter',connections[1].characters[1],{class=0,type='automobile'},false,nil,'hidden-entry',{seat=-1,locked=true}))
assert(#r.sent==after,'Retrying an operation cannot duplicate narration or a private toast')

connections[1].settings.chatServerRoleplayEnabled=true
start=#r.sent
assert(chat.publishAction(1,'try','спробувати дію.','failure',{source='test',id='visible-failure'}))
assert(#deliveriesSince(start,chatContract.messageEvent,1)==1 and #deliveriesSince(start,feedbackEvent)==0,
 'Visible RP already conveys the result and must not duplicate it in a toast')
connections[1].settings.chatServerRoleplayEnabled=false
start=#r.sent
assert(chat.publishAction(1,'try','надати допомогу.','failure',{source='test',id='generic-failure'}))
assert(#deliveriesSince(start,feedbackEvent,1)==1,'Future features get a centralized fallback for failed TRY')
assert(not chat.publishAction(1,'do','Результат.',nil,{feedback={type='invalid',title='x',message='x'}}))
assert(chat.notice(1,'Системне повідомлення.','Система'),'System notices remain available with server RP hidden')
print('PASS: complete tagged RP delivery, manual RP, private reason, no observer toasts, duplicate safety and default fallback')

for _,visible in ipairs({true,false})do
 connections[1].settings.chatServerRoleplayEnabled=visible
 for _,success in ipairs({true,false})do
  local start=#r.sent
  local id='pick:'..tostring(visible)..':'..tostring(success)
  local V=e.Volia.Vehicle;local car={class=0,type='automobile'}
  assert(V.publishCompleted(1,'lockpickStart',connections[1].characters[1],car,id))
  assert(V.publishAttempt(1,'lockpick',connections[1].characters[1],car,success,nil,id,{alarm=not success}))
  local messages=deliveriesSince(start,chatContract.messageEvent,1)
  assert(#messages==3 and messages[1].args[1].message.automatic and messages[2].args[1].message.automatic and messages[3].args[1].message.automatic,
   'Lockpicking uses the core automatic RP marker for ME, TRY and DO')
  local feedback=deliveriesSince(start,feedbackEvent)
  assert(#feedback==((not visible and not success)and 1 or 0),'Core preference determines personal failure feedback; no feature duplicate')
  if #feedback>0 then assert(feedback[1].player==1 and feedback[1].args[1].message:find('сигналізація',1,true))end
  local after=#r.sent
  V.publishAttempt(1,'lockpick',connections[1].characters[1],car,success,nil,id,{alarm=not success})
  assert(#r.sent==after,'A retried lockpick result cannot duplicate feedback')
 end
end
print('PASS: lockpicking respects core automatic roleplay and private-feedback preferences')
