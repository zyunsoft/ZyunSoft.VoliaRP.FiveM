local lastVoiceStatus

CreateThread(function()
	while true do
		local rawVoiceStatus = NetworkIsPlayerTalking(PlayerId())
		-- Enhanced може повертати числовий BOOL; у Lua число 0 також істинне.
		local isVoiceActive = rawVoiceStatus == true or rawVoiceStatus == 1
		if isVoiceActive ~= lastVoiceStatus then
			lastVoiceStatus = isVoiceActive
			TriggerEvent('volia:voice:status-changed', isVoiceActive)
		end

		Wait(150)
	end
end)
