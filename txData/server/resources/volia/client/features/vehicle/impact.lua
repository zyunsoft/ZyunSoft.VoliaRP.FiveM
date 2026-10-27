-- GTA owns collision detection, glass, ragdoll and momentum. The seatbelt module
-- owns each ped's FlyThroughWindscreen flag. No scripted teleport or impulse.
local config = Volia.Vehicle.Windscreen
local applied = false
local ok, result = pcall(SetFlyThroughWindscreenParams, config.minimumSpeed,
	config.secondaryThreshold, config.modifier, config.minimumDamage)
if ok and (result == true or result == 1) then
	applied = true
else
	Volia.Logger.warn('Не вдалося налаштувати штатний виліт через лобове скло; використовуються параметри гри.')
end
AddEventHandler('onClientResourceStop',function(resource)
	if resource ~= GetCurrentResourceName() or not applied then return end
	SetFlyThroughWindscreenParams(35.0,40.0,17.0,2000.0)
	applied = false
end)
