local snapshotRetryGeneration = 0
local characterPreview = VoliaCharacterPreview
local playerGuard = VoliaPlayerGuard
local loadingScreenClosed = false
local uiReadyTimeoutMilliseconds = 15000

local function closeLoadingScreen()
	VoliaInterfaceFocus.setAvailable(true)
	if loadingScreenClosed then return end
	loadingScreenClosed = true
	ShutdownLoadingScreenNui()
	ShutdownLoadingScreen()
	DoScreenFadeIn(500)
end

local function requestSnapshotWithRetry()
    snapshotRetryGeneration = snapshotRetryGeneration + 1
    local generation = snapshotRetryGeneration

    CreateThread(function()
        for _ = 1, 15 do
            if generation ~= snapshotRetryGeneration
                or VoliaClientPlayerState.getSnapshot() ~= nil then
                return
            end

            VoliaRequestBus.send("state.requestSnapshot")
            Wait(1000)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	VoliaInterfaceFocus.set("bootstrap", "exclusive")
	requestSnapshotWithRetry()
	local runtimeGeneration = VoliaClientRuntime.captureGeneration()
	Citizen.SetTimeout(uiReadyTimeoutMilliseconds, function()
		if loadingScreenClosed or not VoliaClientRuntime.isCurrent(runtimeGeneration) then return end
		loadingScreenClosed = true
		VoliaInterfaceFocus.setAvailable(false)
		VoliaInterfaceFocus.release("bootstrap")
		ShutdownLoadingScreenNui()
		ShutdownLoadingScreen()
		DoScreenFadeIn(500)
		print("[Volia] UI не підтвердив готовність за 15 секунд; focus безпечно вимкнено")
	end)
end)

AddEventHandler("volia:ui:ready", closeLoadingScreen)

AddEventHandler("onClientResourceStop", function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	VoliaClientRuntime.stop()
	snapshotRetryGeneration = snapshotRetryGeneration + 1
	characterPreview.onResourceStop()
	VoliaPlayerSpawn.onResourceStop()
	playerGuard.onResourceStop()
	VoliaInterfaceFocus.shutdown()
end)

AddEventHandler("playerSpawned", function()
    local playerState = VoliaClientPlayerState.getSnapshot()
    if playerState ~= nil then
        VoliaPlayerGuard.onStateChanged(playerState)
    end
end)
