-- Recipient preferences and private outcomes belong to the shared delivery policy.
local Feedback = {}
Volia.Player.ActionFeedback = Feedback
local config = Volia.UI.Contracts.actionFeedback
local tones = {error=true, warning=true, info=true, success=true}

function Feedback.roleplayEnabled(player)
 local connection = Volia.ServiceClient.Server.PlayerConnection.get(player)
 return connection ~= nil and (type(connection.settings) ~= 'table' or connection.settings.chatServerRoleplayEnabled ~= false)
end

function Feedback.validate(details)
 return type(details)=='table' and tones[details.type]==true
  and type(details.title)=='string' and #details.title>0 and #details.title<=config.maximumTitleBytes
  and type(details.message)=='string' and #details.message>0 and #details.message<=config.maximumTextBytes
end

-- Callers provide facts, never inferred from the wording of an RP message.
-- The event is private and carries character identity to reject delayed delivery.
function Feedback.publish(player, characterId, id, details)
 if not Feedback.validate(details)
  or type(id)~='string' or #id<1 or #id>96 then return false end
 local connection = Volia.ServiceClient.Server.PlayerConnection.get(player)
 local screen = Volia.UI.Screens.get(player)
 if not connection or not screen or screen.id~='game'
  or Volia.Player.State.getSelectedCharacterId(player)~=characterId then return false end
 return pcall(TriggerClientEvent,config.event,player,{
  characterId=characterId,id=id,type=details.type,title=details.title,message=details.message,
 })
end

function Feedback.publishIfHidden(player, characterId, id, details)
 if Feedback.roleplayEnabled(player) then return false end
 return Feedback.publish(player, characterId, id, details)
end
