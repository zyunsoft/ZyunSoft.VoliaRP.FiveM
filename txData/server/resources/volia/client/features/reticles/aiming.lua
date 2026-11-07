local red=false
local stopped=false
Volia.Reticles.register({id='aiming',priority=100,resolve=function(context)
 if context.aiming and Volia.Aiming.isAiming() then return {danger=red} end
 if Volia.Player.Pointing and Volia.Player.Pointing.isActive() then return {danger=false} end
end})
CreateThread(function()
 while not stopped do
  if Volia.UI.isScreenActive('game') and Volia.UI.isGameplayInputAvailable() and Volia.Aiming.isAiming() then
   red=Volia.Aiming.livingTarget();Wait(50)
  else red=false;Wait(100)end
 end
end)
CreateThread(function()
 while not stopped do
  if Volia.UI.isScreenActive('game') and Volia.Aiming.isAiming() then HideHudComponentThisFrame(14);Wait(0)else Wait(100)end
 end
end)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()then stopped=true end end)
