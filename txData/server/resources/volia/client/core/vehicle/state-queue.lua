-- One bounded queue for a client's owned vehicles; preserve the existing network protocol.
local Sync=Volia.Vehicle.State.Sync
local Queue={};Sync.Queue=Queue
local pending,urgent,normal={},{},{}
local stopped=false
local flush
function Queue.enqueue(key,event,args,valid,sent,priority)
 local old=pending[key]
 if old then
  old.event,old.args,old.valid,old.sent=event,args,valid,sent
  if priority and not old.priority then old.priority=true;urgent[#urgent+1]=old;SetTimeout(0,function()if not stopped then flush()end end)end
  return
 end
 local item={key=key,event=event,args=args,valid=valid,sent=sent,priority=priority}
 pending[key]=item
 local lane=priority and urgent or normal;lane[#lane+1]=item
 if priority or (#urgent+#normal)==1 then SetTimeout(0,function()if not stopped then flush()end end)end
end
function Queue.cancel(key)
 pending[key]=nil
 if not next(pending)then urgent,normal={},{}end
end
function Queue.clear()pending,urgent,normal={},{},{}end
local function take(lane)
 while #lane>0 do
  local item=table.remove(lane,1)
  if pending[item.key]==item then
   local ok,valid=pcall(item.valid)
   if ok and valid then return item end
   if not ok then Volia.Logger.error('Vehicle observation validation failed: '..tostring(valid))end
   pending[item.key]=nil
  end
 end
end
local urgentTurn=true
flush=function()
 if not next(pending) or not Volia.Cooldowns.take('vehicle:state:outgoing',2,Sync.config.packetRate)then return end
 local lane=urgentTurn and urgent or normal;urgentTurn=not urgentTurn
 local item=take(lane) or take(lane==normal and urgent or normal)
 if not item then return end
 local ok,err=pcall(TriggerServerEvent,item.event,table.unpack(item.args))
 if not ok then
  normal[#normal+1]=item;Volia.Logger.error('Vehicle observation dispatch failed: '..tostring(err));return
 end
 pending[item.key]=nil
 local completed,failure=pcall(item.sent)
 if not completed then Volia.Logger.error('Vehicle observation dispatch callback failed: '..tostring(failure))end
end
CreateThread(function()while not stopped do flush();Wait(next(pending) and 100 or 250)end end)
AddEventHandler('volia:player:character:loading',Queue.clear)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()then stopped=true;Queue.clear()end end)
