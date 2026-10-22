local config=Volia.UI.Contracts.chat
local history={}
Volia.UI.serverCallback('chat-send')
RegisterNetEvent(config.messageEvent,function(message)
	if type(message)~='table' or type(message.id)~='string' then return end
	for _, entry in ipairs(history) do if entry.id==message.id then return end end
	history[#history+1]=message
	if #history>config.maximumHistory then table.remove(history,1) end
	Volia.UI.send({type='chat:message',payload=message})
end)
AddEventHandler('volia:ui:ready',function()
	if #history>0 then Volia.UI.send({type='chat:message',payload=history}) end
end)
