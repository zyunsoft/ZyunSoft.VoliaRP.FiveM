local Identity={};Volia.Player.Identity=Identity
function Identity.capture(player,character)
 if not character then
  local connection=Volia.ServiceClient.Server.PlayerConnection.get(player)
  local id=Volia.Player.State.getSelectedCharacterId(player)
  for _,item in ipairs(connection and connection.characters or {}) do if item.id==id then character=item;break end end
 end
 if not character then return end
 local persistence=Volia.Player.CharacterStatePersistence
 return {characterId=tostring(character.id),publicId=player,firstName=character.firstName,lastName=character.lastName,gender=character.gender,
  sessionId=persistence and persistence.sessionId(player)}
end
function Identity.visible(identity,viewerId)
 if not identity then return end
 local known=identity.characterId==tostring(viewerId)
  or Volia.Player.ChatAcquaintanceResolver.isAcquainted(identity.characterId,tostring(viewerId))
 return {label=known and type(identity.firstName)=='string'and type(identity.lastName)=='string'and (identity.firstName..' '..identity.lastName) or (tonumber(identity.gender)==2 and 'Незнайомка' or 'Незнайомець'),publicId=identity.publicId}
end
