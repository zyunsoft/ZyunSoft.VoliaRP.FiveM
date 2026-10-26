-- Тестові заглушки: довільні контури, не обміряні межі об’єктів.
-- Вершини x/y/z йдуть послідовно по периметру; мінімум чотири.
-- depth/height задають відступ нижче/вище діапазону Z вершин.
local definitions = {
	{
		id = 'legion-yellow', type = 'yellow', name = 'Legion Square — тестовий зовнішній контур', bucket = 0, priority = 0,
		depth = 3, height = 15,
		points = {
			{ x = 95, y = -1045, z = 29 },
			{ x = 345, y = -1030, z = 30 },
			{ x = 365, y = -890, z = 31 },
			{ x = 290, y = -790, z = 32 },
			{ x = 135, y = -805, z = 31 },
			{ x = 70, y = -940, z = 29 },
		},
	},
	{
		id = 'legion-green', type = 'green', name = 'Legion Square — тестовий контур із вирізом', bucket = 0, priority = 0,
		depth = 3, height = 10,
		points = {
			{ x = 175, y = -965, z = 29.8 },
			{ x = 255, y = -955, z = 30.4 },
			{ x = 270, y = -910, z = 31 },
			{ x = 225, y = -910, z = 31.1 },
			{ x = 225, y = -875, z = 31.2 },
			{ x = 170, y = -890, z = 30.3 },
		},
	},
	{
		id = 'pillbox-yellow', type = 'yellow', name = 'Pillbox Hill — тестовий зовнішній контур', bucket = 0, priority = 0,
		depth = 3, height = 15,
		points = {
			{ x = 200, y = -700, z = 39 },
			{ x = 410, y = -670, z = 44 },
			{ x = 425, y = -540, z = 48 },
			{ x = 330, y = -485, z = 47 },
			{ x = 205, y = -530, z = 41 },
		},
	},
	{
		id = 'pillbox-green', type = 'green', name = 'Pillbox Hill — тестовий чотирикутник', bucket = 0, priority = 0,
		depth = 3, height = 12,
		points = {
			{ x = 265, y = -625, z = 42 },
			{ x = 335, y = -642, z = 43 },
			{ x = 355, y = -575, z = 45 },
			{ x = 280, y = -550, z = 44 },
		},
	},
	{
		id = 'mission-row-green', type = 'green', name = 'Mission Row — тестовий Г-подібний контур', bucket = 0, priority = 0,
		depth = 3, height = 12,
		points = {
			{ x = 390, y = -1010, z = 29 },
			{ x = 465, y = -1010, z = 30 },
			{ x = 465, y = -970, z = 31 },
			{ x = 440, y = -970, z = 31 },
			{ x = 440, y = -940, z = 31.5 },
			{ x = 390, y = -940, z = 30 },
		},
	},
}
Volia.World.Zones.Provider = { list = function() return definitions end }
