local config = Volia.UI.Contracts.actionFeedback
local tones = {error=true, warning=true, info=true, success=true}
local seen, order = {}, {}
local loading = false
local function reset() seen,order={},{} end

RegisterNetEvent(config.event,function(payload)
 if source~=65535 or loading or type(payload)~='table' or not Volia.UI.isScreenActive('game')
  or type(payload.characterId)~='string' or #payload.characterId<1 or #payload.characterId>64
  or payload.characterId~=Volia.Player.CharacterSession.getId()
  or type(payload.id)~='string' or #payload.id<1 or #payload.id>96
  or tones[payload.type]~=true
  or type(payload.title)~='string' or #payload.title<1 or #payload.title>config.maximumTitleBytes
  or type(payload.message)~='string' or #payload.message<1 or #payload.message>config.maximumTextBytes
  or seen[payload.id] then return end
 seen[payload.id]=true;order[#order+1]=payload.id
 if #order>config.maximumRemembered then seen[table.remove(order,1)]=nil end
 Volia.UI.send({type='ui:notification',payload={type=payload.type,title=payload.title,message=payload.message}})
end)
AddEventHandler('volia:player:character:loading',function() loading=true;reset()end)
AddEventHandler('volia:player:character:spawned',function() loading=false end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource==GetCurrentResourceName()then reset()end
end)
