CreateThread(function()
	while not NetworkIsSessionStarted() do
		Wait(0)
	end

	-- Native не має офіційного повного переліку компонентів, тому
	-- застосовуємо весь доступний діапазон ID від 0 до 15.
	for componentId = 0, 15 do
		SetMinimapComponent(componentId, true, 0)
	end
end)
