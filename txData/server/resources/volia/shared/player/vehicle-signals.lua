local Signals = {stateKey='volia:vehicle:signals'}
Volia.Vehicle.Signals = Signals

function Signals.isMode(value)
	return value=='off' or value=='left' or value=='right' or value=='hazards'
end

function Signals.toggle(current, requested)
	if requested~='left' and requested~='right' and requested~='hazards' then return nil end
	return current==requested and 'off' or requested
end

function Signals.mask(mode)
	return mode=='left' and 1 or mode=='right' and 2 or mode=='hazards' and 3 or 0
end
