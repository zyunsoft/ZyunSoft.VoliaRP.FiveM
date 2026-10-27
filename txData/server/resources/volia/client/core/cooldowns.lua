local Cooldowns = Volia.Cooldowns

function Cooldowns.notifyBlocked()
	if not Cooldowns.try('core:cooldown-notification', 1500) then return end
	Volia.UI.send({type='ui:notification',payload={type='warning',title='Дія недоступна',
		message='Зачекайте перед наступною дією.'}})
end

function Cooldowns.tryAction(key, milliseconds)
	local allowed, remaining = Cooldowns.try(key, milliseconds)
	if not allowed then Cooldowns.notifyBlocked() end
	return allowed, remaining
end

CreateThread(function()
	while true do
		Wait(60000)
		Volia.Cooldowns.prune()
	end
end)
