local Operator = Volia.Admin.Operator
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
Operator.register('recreate-character',function(player,data,done,operation)
	local connection=Connection.get(player)
	local id=State.getSelectedCharacterId(player)
	local screen=Volia.UI.Screens.get(player)
	if not connection or type(data.characterId)~='string' or data.characterId~=id or not screen or screen.id~='game' then
		return done({ok=false,error='Спочатку увійдіть у гру потрібним персонажем.'})
	end
	local character
	for _,item in ipairs(connection.characters) do if item.id==id then character=item;break end end
	if not character or tonumber(character.status)~=2 then return done({ok=false,error='Персонаж уже в редакторі.'}) end
	local position=Volia.Player.CharacterStatePersistence.suspend(player)
	if not position then return done({ok=false,error='Не вдалося зберегти стан персонажа.'}) end
	Volia.ServiceClient.Core.Client.execute({
		scope='user',source=player,userId=connection.userId,operation='player.character.creation.reopen',awaitOutcome=true,
		path='/api/fivem/users/'..connection.userId..'/characters/'..id..'/creation/reopen',method='POST',body={operationId=operation.id},
	},function(response,error)
		local current=Connection.get(player)
		if not operation.isActive() or not current or current.userId~=connection.userId or State.getSelectedCharacterId(player)~=id then
			return done({ok=false,cancelled=true})
		end
		if error or type(response)~='table' or response.id~=id or tonumber(response.status)~=1 then
			TriggerEvent('volia:player:character:playing',player,id)
			return done({ok=false,error='Не вдалося перевести персонажа в режим створення.'})
		end
		Operator.notice(player,'Персонажа переведено в режим створення. Одяг і стан збережено.')
		for _,item in ipairs(current.characters) do
			if item.id==id then
				item.status=response.status;item.hasClothing=response.hasClothing;item.updatedAt=response.updatedAt
				Connection.updateCharacter(current.userId,item)
			end
		end
		if not Volia.Player.CharacterSelection.open(player) then
			DropPlayer(player,'Персонажа переведено в режим створення. Перепідключіться, щоб продовжити.')
		end
		done({ok=true})
	end)
end,true)
