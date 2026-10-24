-- Тимчасовий провайдер: замінюється без зміни резолвера, захисту та HUD.
local definitions = {
	{ id='legion-yellow', type='yellow', name='Legion Square — околиці', center={x=215.0,y=-920.0,z=30.7}, radius=160.0, bucket=0, priority=0 },
	{ id='legion-green', type='green', name='Legion Square', center={x=215.0,y=-920.0,z=30.7}, radius=45.0, bucket=0, priority=0 },
	{ id='pillbox-yellow', type='yellow', name='Pillbox Hill — околиці', center={x=307.0,y=-595.0,z=43.3}, radius=120.0, bucket=0, priority=0 },
	{ id='pillbox-green', type='green', name='Pillbox Hill', center={x=307.0,y=-595.0,z=43.3}, radius=45.0, bucket=0, priority=0 },
	{ id='mission-row-green', type='green', name='Mission Row', center={x=425.1,y=-979.5,z=30.7}, radius=40.0, bucket=0, priority=0 },
}
Volia.World.Zones.Provider = { list = function() return definitions end }
