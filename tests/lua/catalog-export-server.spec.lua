local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local command,writes={},{}
local payload={version=1,scope='all',complete=true,catalogs={{id='character',data={complete=true}},{id='vehicle',data={complete=true}}}}
r.players[1]='Fixture';r.players[2]='Admin'
e.RegisterCommand=function(name,fn,restricted)assert(restricted,'Server console command must use the standard ACL');command[name]=fn end
e.Volia.Admin={Operator={allowed=function(player)return player==2 end,notice=function(player,message)e.TriggerClientEvent('volia:catalog:export-saved',player,message)end,register=function(id,run)command[id]=run end}}
e.json={decode=function(value)if value=='bad' then error('bad json')end;return payload end}
local save=true
e.SaveResourceFile=function(resource,path,body,length)
	assert(resource=='volia' and path:match('^game%-catalog%-%d+%-%d+%-%d+%.json$') and length==#body)
	writes[#writes+1]={path=path,body=body};return save
end
r.load('shared/core/cooldowns.lua')
r.load('server/features/admin/catalog-export.lua')
local function start(player,args)
 if player==0 then player=2 end
 r.call(command['catalog-export'],player,{})
end
local function ticket()
	for id=#r.sent,1,-1 do local event=r.sent[id];if event.event=='volia:catalog:export' then return event.args[1]end end
end
start(1);assert(#r.sent==1 and r.sent[1].event=='volia:catalog:export-saved','Denied players receive feedback instead of silently failing')
assert(not ticket(),'Ordinary players cannot request catalog work or server writes')
start(0,{'1'});local first=ticket();assert(first)
start(0,{'1'});assert(ticket()==first,'An active job cannot be replaced')
r.emit('volia:catalog:export-result',1,first,'valid')
r.emit('volia:catalog:export-result',2,'wrong','valid')
assert(#writes==0,'Wrong source and token are rejected')
r.emit('volia:catalog:export-result',2,first,'valid')
assert(#writes==1)
r.emit('volia:catalog:export-result',2,first,'valid');assert(#writes==1,'Tickets are single use')
start(0,{'1'});r.emit('volia:catalog:export-result',2,ticket(),'bad');assert(#writes==1)
start(0,{'1'});payload={version=1,scope='all',complete=true,catalogs={'wrong','wrong'}}
r.emit('volia:catalog:export-result',2,ticket(),'valid');assert(#writes==1,'Malformed catalog models cannot crash or write a file')
payload={version=1,scope='all',complete=true,catalogs={{id='character',data={complete=true}},{id='vehicle',data={complete=true}}}}
start(0,{'1'});local expired=ticket();r.advance(300001)
r.emit('volia:catalog:export-result',2,expired,'valid');assert(#writes==1,'Timed-out uploads are rejected')
start(0,{'1'});local disconnected=ticket();r.emit('playerDropped',2)
r.emit('volia:catalog:export-result',2,disconnected,'valid');assert(#writes==1)
start(2,{'1'});assert(ticket()~=disconnected,'Administrators can target a connected player after cleanup')
save=false;r.emit('volia:catalog:export-result',2,ticket(),'valid');assert(#writes==2)
assert(r.sent[#r.sent].args[1]:find('Не вдалося записати',1,true),'File write failure is delivered personally without console spam')
save=true
print('PASS: operator catalog contribution, single-use tickets, payload validation, timeout, disconnect and write failures')
