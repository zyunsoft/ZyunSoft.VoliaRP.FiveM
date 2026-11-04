local fixture=dofile('tests/lua/vehicle-entry-fixture.lua')
local function seatLayout(s)
 s.bones={seat_dside_f=0,seat_pside_f=1,seat_dside_r=2,seat_pside_r=3}
 s.bonePositions={[0]={x=-0.6,y=0.8,z=0},[1]={x=0.6,y=0.8,z=0},[2]={x=-0.6,y=-0.8,z=0},[3]={x=0.6,y=-0.8,z=0}}
end
for _,case in ipairs({{-2,1,-1},{2,1,0},{-2,-1,1},{2,-1,2}})do
 local r,e,s=fixture();seatLayout(s);s.x,s.y=case[1],case[2]
 s.tap();assert(s.request.seat==case[3],'Tap chooses the physically closest free seat, including the rear row')
end
do
 local r,e,s=fixture();seatLayout(s);s.x,s.y=0.7,0.9;s.seats[0]=true
 s.tap();assert(s.request.seat==-1,'An occupied nearest seat falls back by distance rather than by side')
end
do
 local r,e,s=fixture();seatLayout(s);s.x,s.y=2,1
 for _,point in pairs(s.bonePositions)do point.x,point.y=-point.y,point.x end
 s.tap();assert(s.request.seat==2,'Seat distance uses world coordinates on rotated vehicles')
end
do
 local r,e,s=fixture();s.x,s.y=2,-1
 s.tap();assert(s.request.seat==2,'Missing standard bones use the nearest estimated row rather than a front-seat preference')
end
do
 local r,e,s=fixture();seatLayout(s);s.passengers=7;s.x,s.y=-1,-3
 s.bones.seat_dside_r1=4;s.bonePositions[4]={x=-0.6,y=-3,z=0}
 s.tap();assert(s.request.seat==3,'Additional rear rows participate in nearest-seat selection')
end
do
 local r,e,s=fixture();s.seats={[-1]=true,[0]=true,[1]=true,[2]=true}
 s.tap();assert(s.requests==0,'A full vehicle cannot start an entry request')
end
print('PASS: nearest free seats, all four corners, occupied fallback, rotated models, missing bones, extra rows and full occupancy')
for _,side in ipairs({-1,1})do
 local r,e,s=fixture();seatLayout(s)
 s.entryPoints={[0]={x=-1.1,y=-0.3,z=0},[1]={x=1.1,y=-0.3,z=0},[2]={x=-1.1,y=-1.4,z=0},[3]={x=1.1,y=-1.4,z=0}}
 s.x,s.y=side*1.2,-0.2
 s.tap();assert(s.request.seat==(side==-1 and -1 or 0),'Standing beside the front doorway selects the front seat even behind the cushion midpoint')
end
do
 local r,e,s=fixture();seatLayout(s)
 s.entryPoints={[0]={x=-1.1,y=-0.3,z=0},[1]={x=1.1,y=-0.3,z=0},[2]={x=-1.1,y=-1.4,z=0},[3]={x=1.1,y=-1.4,z=0}}
 for _,point in pairs(s.entryPoints)do point.x,point.y=-point.y,point.x end
 s.x,s.y=0.3,-1.2;s.missingDoor=0
 s.tap();assert(s.request.seat==-1,'Rotated entry anchors remain usable after the driver door is broken off')
end
print('PASS: front-door entry zones on both sides, rotation and missing driver door')
do
 local r,e,s=fixture()
 s.tap();assert(s.requests==1 and s.request.seat==-1)
 s.reply({ok=true,allowed=true,token='entry:1'});r.advance(2);assert(s.tasks==1 and s.shuffleBlocked)
 s.occupied=10;r.advance(50);assert(s.confirmation and s.confirmation.token=='entry:1' and s.confirmation.seated);s.occupied=0;s.trying=0;r.advance(1001);s.tap()
 assert(s.requests==2,'Completed entry must release authorization for the next attempt')
end
do
 local r,e,s=fixture()
 local opened=0;e.AddEventHandler('volia:context-menu:target:vehicle-seats:open',function(vehicle) assert(vehicle==10);opened=opened+1 end)
 s.held=true;s.pressed=true;r.advance(451)
 assert(opened==1 and s.requests==0,'Holding F opens seat selection without starting entry')
end
do
 local r,e,s=fixture();s.tap();s.seats[-1]=true;s.reply({ok=true,allowed=true});r.advance(2)
 assert(s.tasks==0 and s.cancelled>0,'A seat occupied during the server request cannot be entered')
end
do
 local r,e,s=fixture();local result
 e.Volia.Vehicle.Entry.requestSeat(10,-1,function(v) result=v end,true)
 s.reply({ok=true,allowed=true});s.seats[-1]=true;r.advance(200)
 assert(result.ok and s.tasks==0 and s.cancelled>0,'Seat availability is rechecked after menu closing')
 r.advance(1000);s.seats[-1]=nil;s.tap();assert(s.requests==2,'A cancelled delayed task does not lock future entry')
end
do
 local r,e,s=fixture();s.tap();s.screen=false;r.emit('volia:ui:screen:applied',0,{id='character-selection'})
 s.screen=true;s.reply({ok=true,allowed=true});r.advance(200)
 assert(s.tasks==0,'Replies from a previous gameplay screen cannot start entry')
end
do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=false});r.advance(2);assert(s.locked and s.tasks==1)
 s.x=8;r.advance(2);assert(not s.locked,'Moving away cancels the locked-door task and restores locks')
end
do
 local r,e,s=fixture();s.taskFails=true;s.tap();s.reply({ok=true,allowed=true});r.advance(1001)
 s.taskFails=false;s.tap();assert(s.requests==2 and s.cancelled>0,'A native task failure cannot retain entry authorization')
end
print('PASS: tap/hold entry, cancellation, seat races, stale replies, movement and native task failure')

do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=true});r.advance(2)
 s.trying=0;s.getting=true -- GTA can remain in an entry transition without reporting a target.
 r.advance(5100)
 assert(s.occupied==10 and s.placements==1 and s.tasks==1 and s.requests==1, 'Stuck entry falls back to seating under the original authorization')
 assert(s.hardClears==1 and s.cancelled==0, 'The stuck task is cleared while the engine entry snapshot is retained')
end
do
 local r,e,s=fixture();local result
 e.Volia.Vehicle.Entry.requestSeat(10,1,function(v) result=v end,true)
 s.reply({ok=true,allowed=true});r.advance(5300)
 assert(result.ok and s.occupied==10 and s.placementSeat==1,'Fallback uses the chosen passenger seat rather than switching to the driver seat')
end
for _,reason in ipairs({'occupied','locked','distant','other-vehicle'}) do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=true});r.advance(2)
 if reason=='occupied' then s.seats[-1]=true
 elseif reason=='locked' then s.lockStatus=2
 elseif reason=='distant' then s.x=9
 else s.occupied=11 end
 local beforeClears=s.hardClears or 0
 r.advance(6500)
 assert(s.tasks==1 and s.taskFlag==1 and s.occupied~=10,'Fallback must not bypass '..reason)
 if reason=='other-vehicle' then assert((s.hardClears or 0)==beforeClears,'Cancelling old entry must not clear tasks in a different vehicle') end
end
do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=false});r.advance(6500)
 assert(s.tasks==1 and s.taskFlag==1 and s.occupied==0 and not s.locked,'Policy denial never permits fallback seating')
end
do
 local r,e,s=fixture();s.warpFails=true;s.tap();s.reply({ok=true,allowed=true});r.advance(6200)
 assert(s.occupied==0 and s.trying==0 and s.hardClears==2,'Even an unsuccessful fallback cannot retain the stuck native task')
 s.tap();assert(s.requests==2,'A failed fallback restores the ability to try again')
end
do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=true});r.advance(2);s.occupied=10;s.trying=0;r.advance(6500)
 assert(s.tasks==1 and not s.hardClears,'Normal successful seating is never interrupted or retried')
end
print('PASS: authorized fallback, selected seat, stalled native transition, failure deadline and access/range guards')

for _,seat in ipairs({-1,0,1}) do
 local r,e,s=fixture();s.upsideDown=true
 e.Volia.Vehicle.Entry.requestSeat(10,seat,function(v) assert(v.ok) end,true)
 s.reply({ok=true,allowed=true});r.advance(200)
 assert(s.occupied==10 and s.placementSeat==seat and s.placements==1 and s.tasks==0, 'An overturned vehicle uses immediate direct placement into the chosen seat')
 r.advance(6000);assert(s.placements==1 and s.cancelled==0, 'Successful direct placement is not repeated and preserves the engine snapshot')
end
do
 local r,e,s=fixture();s.upsideDown=true;s.tap();s.reply({ok=true,allowed=false});r.advance(6500)
 assert(not s.placements and s.occupied==0, 'An overturned vehicle cannot bypass a denied entry policy')
end
print('PASS: immediate direct placement for overturned vehicles and chosen driver/passenger seats')

for _,kind in ipairs({'motorcycle','bicycle','boat','helicopter','plane'}) do
 local r,e,s=fixture();s.nonCar=true;s.passengers=1
 e.Volia.Vehicle.Entry.requestSeat(10,0,function(v) assert(v.ok) end,true)
 s.reply({ok=true,allowed=true});r.advance(200)
 assert(s.occupied==10 and s.placementSeat==0 and s.tasks==0, 'Direct passenger entry for '..kind)
end
do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=true});r.advance(2)
 s.occupied=10;s.getting=true;s.notSeated=true
 r.advance(5300)
 assert(s.placements==1 and not s.notSeated and not s.getting,'A vehicle reference during an unfinished entry must not count as completed seating')
end
print('PASS: non-car passengers and unfinished GTA entry transitions')

do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=false});r.advance(1100)
 assert(s.locked,'The visual locked-door attempt can still be running after the shared cooldown')
 s.tap()
 assert(s.requests==2 and not s.locked,'A completed policy refusal must allow a new attempt after cooldown rather than report entry in progress')
end
print('PASS: denied entry animation does not block a new authorized request after cooldown')

for _,reason in ipairs({'distant','ped-replaced','ragdoll','other-vehicle'}) do
 local r,e,s=fixture();local result,completions
 completions=0
 e.Volia.Vehicle.Entry.requestSeat(10,-1,function(value) result=value;completions=completions+1 end)
 local staleReply=s.response
 if reason=='distant' then s.x=20
 elseif reason=='ped-replaced' then e.PlayerPedId=function() return 2 end
 elseif reason=='ragdoll' then e.IsPedRagdoll=function() return true end
 else s.occupied=11 end
 r.advance(2)
 assert(result and not result.ok and completions==1,'Pending entry is cancelled immediately when '..reason)
 staleReply({ok=true,allowed=true});r.advance(2)
 assert(s.tasks==0 and completions==1,'A late server reply cannot resume a cancelled entry')
 r.advance(11000);assert(completions==1,'Cancelled request timers cannot complete callbacks twice')
end
do
 local r,e,s=fixture();local result
 e.Volia.Vehicle.Entry.requestSeat(10,-1,function(value) result=value end,true)
 s.reply({ok=true,allowed=true})
 s.x=20;r.advance(1);s.x=0;r.advance(200)
 assert(result.ok and s.tasks==0,'A cancelled delayed entry must stay cancelled even if the target returns before the task starts')
end
print('PASS: pending entry cancellation, stale replies, single completion and delayed task invalidation')

do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=false});r.advance(2)
 s.trying=0;s.getting=false;r.advance(2)
 assert(not s.hardClears and not s.softClears and not s.locked,
  'A naturally completed locked-door gesture is not interrupted with a task reset')
end
do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=false});r.advance(4100)
 assert(not s.hardClears and s.softClears==1 and not s.locked,
  'A timed-out refusal cancels smoothly instead of exposing the reference pose')
end

do
 local r,e,s=fixture();s.consumed=true;s.tap()
 assert(s.requests==0,'The F press used to cancel pushing must not start entry')
 s.pressed=false;s.released=false;s.consumed=false;s.tap();assert(s.requests==1,'A new F press after release may enter normally')
end
do
 local r,e,s=fixture();s.tap();s.reply({ok=true,allowed=false});r.advance(2)
 assert(s.locked)
 r.emit('onClientResourceStop',0,'volia')
 assert(not s.locked,'Resource shutdown restores the temporary locked-door animation flag')
end

do
 local r,e,s=fixture()
 s.tap();s.model=8;s.reply({ok=true,allowed=true,token='stale:model'});r.advance(2)
 assert(s.tasks==0 and not s.confirmation, 'A delayed permission cannot enter a replacement model using the same handle')
end

for _,reported in ipairs({true,false}) do
 local r,e,s=fixture()
 s.warpFails=true;s.confirmResult={ok=true,reported=reported}
 s.tap();s.reply({ok=true,allowed=true,token='entry:failed'})
 r.advance(6200)
 assert(s.confirmation and not s.confirmation.seated)
 local count=0
 for _,message in ipairs(r.sent) do if message.type=='ui:notification' then count=count+1 end end
 assert(count==(reported and 0 or 1), 'A delivered TRY suppresses the duplicate toast; a missing report retains feedback')
end

local missingFixture=dofile('tests/lua/vehicle-entry-fixture.lua')
local mr,me,ms=missingFixture();ms.lockStatus=2;ms.missingDoor=0
ms.tap();ms.reply({ok=true,allowed=true,token='missing-door'});mr.advance(5100)
assert(ms.occupied==10 and ms.placementSeat==-1 and ms.lockStatus==2,'Authorized fallback uses the missing driver door without globally unlocking')
mr,me,ms=missingFixture();ms.lockStatus=2;ms.missingDoor=1
ms.tap();ms.reply({ok=true,allowed=true,token='wrong-door'});mr.advance(5100)
assert(ms.occupied==0 and not ms.placements,'Another missing door cannot bypass the selected locked door')
