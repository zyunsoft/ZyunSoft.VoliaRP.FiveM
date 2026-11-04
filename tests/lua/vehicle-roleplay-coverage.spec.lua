local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
local messages,seen={},{}
e.Volia.Player.Chat={publishAction=function(_,kind,text,result,options)
 assert(type(text)=='string' and #text>0)
 if options then
  assert(#options.source<=32 and #options.id<=64,'Narration identities must fit the real chat API')
  local key=options.source..':'..options.id
  if seen[key] then return seen[key].text==text and seen[key].result==result end
  seen[key]={text=text,result=result}
 end
 messages[#messages+1]={kind=kind,text=text,result=result,feedback=options and options.feedback};return true
end}
r.load('server/features/vehicle/chat.lua')
local V=e.Volia.Vehicle
local car={class=0,type='automobile'}
for _,action in ipairs({'enter','exit','startEngine','stopEngine','toggleLocks','seatTransfer','seatSwap','push','lockpick','hotwire'}) do
 for _,success in ipairs({true,false}) do
  local before=#messages;local id=action..':'..tostring(success)
  assert(V.publishAttempt(1,action,{gender=2},car,success,true,id,{seat=0}))
  assert(#messages==before+2 and messages[before+1].kind=='try' and messages[before+2].kind=='do',
   action..' must narrate both the attempt and its specific outcome')
  assert(messages[before+1].result==(success and 'success' or 'failure'))
  assert(messages[before+1].feedback==false,'TRY defers private feedback to the terminal outcome')
  if not success then assert(messages[before+2].feedback.message==messages[before+2].text and messages[before+2].feedback.type=='error','All failed vehicle actions provide their specific reason centrally')else assert(messages[before+2].feedback==nil)end
  assert(V.publishAttempt(1,action,{gender=2},car,success,true,id,{seat=0}) and #messages==before+2,
   'Retries cannot duplicate either part of '..action)
 end
end
local beforeFlip=#messages
assert(not V.publishAttempt(1,'flip',{gender=1},car,false,nil,'flip:rejected'))
assert(#messages==beforeFlip,'Flipping never emits TRY')
assert(V.publishOutcome(1,'flip',car,false,'flip:failed',{feedback=false}))
assert(#messages==beforeFlip+1 and messages[#messages].kind=='do' and messages[#messages].feedback==false,
 'Failed recovery emits one factual DO; the request response supplies the error toast')
assert(V.publishOutcome(1,'flip',car,false,'flip:failed',{feedback=false}) and #messages==beforeFlip+1,
 'Duplicate failure does not repeat the DO')
for _,action in ipairs({'flipStart','seatTransferStart','seatSwapStart','push','lockpickStart','hotwireStart'}) do
 local before=#messages
 assert(V.publishCompleted(1,action,{gender=1},car,'begin:'..action))
 assert(#messages==before+1 and messages[#messages].kind=='me','Preparation cannot claim a completed result: '..action)
end
for _,action in ipairs({'stopEngine','seatTransfer'})do
 local before=#messages
 assert(V.publishCompleted(1,action,{gender=2},car,'done:'..action,{seat=0}))
 assert(#messages==before+2 and messages[before+1].kind=='me' and messages[before+2].kind=='do')
end
local beforeRecovery=#messages
assert(V.publishCompleted(1,'flipStart',{gender=1},car,'recovery'))
assert(not V.publishCompleted(1,'flip',{gender=1},car,'recovery'))
assert(V.publishOutcome(1,'flip',car,true,'recovery'))
assert(V.publishOutcome(1,'flip',car,true,'recovery'))
assert(#messages==beforeRecovery+2 and messages[beforeRecovery+1].kind=='me'
 and messages[beforeRecovery+2].kind=='do','One flip has one preparation ME and one result DO, including retries')
assert(V.formatOutcome('seatbeltOn',car,false):find('залишається відстебнутим'))
assert(V.formatOutcome('seatbeltOff',car,false):find('залишається застебнутим'))
assert(V.formatOutcome('toggleLocks',car,true,nil,false)=='Замки транспорту відімкнені.')
assert(V.formatOutcome('exit',car,false,{belt=true}):find('пасок'))
assert(V.formatOutcome('startEngine',car,false,{unconfirmed=true}):find('не вдалося підтвердити'))
assert(V.formatOutcome('seatTransfer',car,false,{cancelled=true}):find('скасовано'))
assert(V.formatOutcome('enter',car,false,{locked=true,seat=-1})=='Двері автомобіля замкнені; сісти на водійське місце не вдалося.')
print('PASS: all 11 vehicle actions have ordered success/failure narration, factual reasons and idempotent pairs; preparation never claims success')

for _,sample in ipairs({{seat=-1,text='водійське місце'},{seat=0,text='переднє пасажирське місце'},{seat=3,text='пасажирське місце №4'}})do
 for _,action in ipairs({'enter','seatTransfer','seatSwap'})do
  for _,success in ipairs({true,false})do
   assert(V.formatOutcome(action,car,success,{seat=sample.seat}):find(sample.text,1,true),'Both outcomes retain the exact target seat')
  end
 end
end
assert(V.formatOutcome('enter',{type='plane'},true,{seat=-1}):find('місце пілота',1,true))
local beforeExtract=#messages
assert(V.publishCompleted(1,'extractStart',{gender=2},car,'extract',{seat=0}))
assert(V.publishOutcome(1,'extract',car,true,'extract'))
assert(V.publishOutcome(1,'extract',car,true,'extract'))
assert(#messages==beforeExtract+2 and messages[beforeExtract+1].kind=='me'and messages[beforeExtract+2].kind=='do')
assert(V.formatOutcome('extract',car,false):find('не вдалося'))
assert(V.formatOutcome('extract',car,false,{cancelled=true}):find('скасовано'))
local beforeEject=#messages
assert(V.publishCompleted(1,'ejectStart',{gender=1},car,'eject',{seat=2}))
assert(V.publishOutcome(1,'extract',car,true,'eject'))
assert(#messages==beforeEject+2 and messages[beforeEject+1].kind=='me'and messages[beforeEject+2].kind=='do')

for _,action in ipairs({'seatbeltOn','seatbeltOff'})do
 local before=#messages
 assert(not V.publishAttempt(1,action,{gender=2},car,true))
 assert(V.publishCompleted(1,action,{gender=2},car,'belt:'..action))
 assert(#messages==before+2 and messages[before+1].kind=='me' and messages[before+2].kind=='do')
 assert(messages[before+1].text:find(action=='seatbeltOn' and 'застебнула' or 'відстебнула'))
end
print('PASS: seatbelt completion uses factual ME/DO and never TRY')
