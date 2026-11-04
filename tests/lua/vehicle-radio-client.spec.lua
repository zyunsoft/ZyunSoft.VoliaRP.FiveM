local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local vehicle, station, count = 10, 255, 4
local available, allowed, dead, game = true, true, false, true
local pressed, claimed, calls, blocked = {}, {}, {}, {}
e.Volia.UI = {
	isScreenActive = function() return game end,
	isGameplayInputAvailable = function() return available end,
	isGameplayControlConsumed = function(control) return claimed[control] == true end,
}
e.Volia.Player = { Actions = { allows = function(action) assert(action == 'vehicle:radio'); return allowed end } }
e.PlayerPedId = function() return 1 end
e.GetVehiclePedIsIn = function() return vehicle end
e.DoesEntityExist = function() return true end
e.IsEntityDead = function() return dead end
e.DisableControlAction = function(_, control) blocked[control] = true end
e.IsDisabledControlJustPressed = function(_, control) return pressed[control] == true end
e.GetNumUnlockedRadioStations = function() return count end
e.GetPlayerRadioStationIndex = function() return station end
local names = { [0] = 'RADIO_A', [1] = 'RADIO_B', [2] = 'NULL', [3] = 'RADIO_D', [4] = 'RADIO_E' }
e.GetRadioStationName = function(index) return names[index] end
e.SetRadioToStationIndex = function(index) station = index; calls[#calls + 1] = index end
e.SetVehRadioStation = function(entity, name)
	assert(entity == vehicle and name == 'OFF'); station = 255; calls[#calls + 1] = 'OFF'
end
r.load('shared/player/vehicle.lua')
e.NetworkGetNetworkIdFromEntity=function()return 42 end
r.load('client/features/vehicle/radio.lua')
local function press(control)
	pressed = { [control] = true }; r.advance(1); pressed = {}; r.advance(1)
end
r.advance(1)
assert(blocked[81] and blocked[82] and not blocked[85], 'Station controls do not own the engine stop/radio wheel key')
press(81); assert(station == 0, 'Next turns an off radio on at the first station')
press(81); assert(station == 1)
press(81); assert(station == 3, 'Invalid station slots are skipped')
press(81); assert(station == 255, 'Forward cycle includes off')
press(82); assert(station == 3, 'Previous turns an off radio on at the last station')
press(82); assert(station == 1)
press(82); assert(station == 0)
press(82); assert(station == 255, 'Backward cycle includes off')
count = 5; press(82); assert(station == 4, 'Station count follows the game build')
local before = #calls
r.advance(100); assert(#calls == before, 'No repeated change without another edge')
for _, context in ipairs({ 'menu', 'consumed', 'injured', 'dead' }) do
	available = context ~= 'menu'; allowed = context ~= 'injured'; dead = context == 'dead'
	claimed = context == 'consumed' and { [81] = true, [82] = true } or {}
	press(81); press(82); assert(#calls == before, 'Radio respects ' .. context)
end
available, allowed, dead, claimed = true, true, false, {}
pressed = { [81] = true, [82] = true }; r.advance(1); pressed = {}
assert(#calls == before, 'Opposite simultaneous inputs cancel')
vehicle = 0; press(81); r.advance(250); assert(#calls == before, 'No changes on foot')
vehicle = 10; game = false; press(82); r.advance(250); assert(#calls == before, 'No changes outside gameplay')
print('PASS: native radio actions, both directions/off, dynamic stations, input leases and gameplay lifecycle')
