local Cooldowns = Volia.Cooldowns

function Cooldowns.notifyBlocked()
	Volia.UI.send({type='ui:notification',payload={type='warning',title='Дія недоступна',
		message='Зачекайте перед наступною дією.'}})
end

-- Check without starting or extending the action cooldown.
function Cooldowns.checkAction(key)
	local remaining = Cooldowns.remaining(key)
	if remaining > 0 then Cooldowns.notifyBlocked(); return false, remaining end
	return true, 0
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
