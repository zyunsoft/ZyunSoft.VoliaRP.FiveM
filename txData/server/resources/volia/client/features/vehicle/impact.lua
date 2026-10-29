-- GTA owns collision detection, glass, ragdoll and momentum. The seatbelt module
-- owns each ped's FlyThroughWindscreen flag. No scripted teleport or impulse.
local Impact = {}
Volia.Vehicle.Impact = Impact
local config = Volia.Vehicle.Windscreen
local applied, warned = false, false
function Impact.configure()
 local ok, result = pcall(SetFlyThroughWindscreenParams, config.minimumSpeed,
  config.secondaryThreshold, config.modifier, config.minimumDamage)
 if ok and (result == true or result == 1) then
  applied = true
  return true
 end
 if not warned then
  warned = true
  Volia.Logger.warn('Не вдалося налаштувати штатний виліт через лобове скло; використовуються параметри гри.')
 end
 return false
end
function Impact.prepareOccupant(ped)
 -- A player ped can retain disabled ragdoll after preview/spawn/admin actions.
 -- Declare the gameplay requirement through the protection owner, so a live
 -- noRagdoll lease still wins and restores this requirement when released.
 Volia.Player.Protection.setCanRagdoll(ped,true)
 return Impact.configure()
end
Impact.configure()
-- Native tuning is global and can be reset by game/network initialization.
-- Reapply at vehicle/seatbelt lifecycle boundaries, never in a frame loop.
AddEventHandler('onClientResourceStop',function(resource)
 if resource ~= GetCurrentResourceName() or not applied then return end
 ResetFlyThroughWindscreenParams()
 applied = false
end)
