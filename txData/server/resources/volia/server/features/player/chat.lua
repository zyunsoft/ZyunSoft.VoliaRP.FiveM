local Feedback = Volia.Player.ActionFeedback
local Chat = Volia.Player.Chat
assert(type(Chat) == 'table' and type(Chat.Contract) == 'table', 'Не завантажено спільний контракт чату')

-- Відповідність Unicode 16.0.0 для зміни регістру окремих кодових точок, стиснута в діапазони.
local lowerCaseMappings = {
	{0x41,0x5A,32,1},
	{0xC0,0xD6,32,1},
	{0xD8,0xDE,32,1},
	{0x100,0x12E,1,2},
	{0x130,0x130,-199,0},
	{0x132,0x136,1,2},
	{0x139,0x147,1,2},
	{0x14A,0x176,1,2},
	{0x178,0x178,-121,0},
	{0x179,0x17D,1,2},
	{0x181,0x181,210,0},
	{0x182,0x184,1,2},
	{0x186,0x186,206,0},
	{0x187,0x187,1,0},
	{0x189,0x18A,205,1},
	{0x18B,0x18B,1,0},
	{0x18E,0x18E,79,0},
	{0x18F,0x18F,202,0},
	{0x190,0x190,203,0},
	{0x191,0x191,1,0},
	{0x193,0x193,205,0},
	{0x194,0x194,207,0},
	{0x196,0x196,211,0},
	{0x197,0x197,209,0},
	{0x198,0x198,1,0},
	{0x19C,0x19C,211,0},
	{0x19D,0x19D,213,0},
	{0x19F,0x19F,214,0},
	{0x1A0,0x1A4,1,2},
	{0x1A6,0x1A6,218,0},
	{0x1A7,0x1A7,1,0},
	{0x1A9,0x1A9,218,0},
	{0x1AC,0x1AC,1,0},
	{0x1AE,0x1AE,218,0},
	{0x1AF,0x1AF,1,0},
	{0x1B1,0x1B2,217,1},
	{0x1B3,0x1B5,1,2},
	{0x1B7,0x1B7,219,0},
	{0x1B8,0x1B8,1,0},
	{0x1BC,0x1BC,1,0},
	{0x1C4,0x1C4,2,0},
	{0x1C5,0x1C5,1,0},
	{0x1C7,0x1C7,2,0},
	{0x1C8,0x1C8,1,0},
	{0x1CA,0x1CA,2,0},
	{0x1CB,0x1DB,1,2},
	{0x1DE,0x1EE,1,2},
	{0x1F1,0x1F1,2,0},
	{0x1F2,0x1F4,1,2},
	{0x1F6,0x1F6,-97,0},
	{0x1F7,0x1F7,-56,0},
	{0x1F8,0x21E,1,2},
	{0x220,0x220,-130,0},
	{0x222,0x232,1,2},
	{0x23A,0x23A,10795,0},
	{0x23B,0x23B,1,0},
	{0x23D,0x23D,-163,0},
	{0x23E,0x23E,10792,0},
	{0x241,0x241,1,0},
	{0x243,0x243,-195,0},
	{0x244,0x244,69,0},
	{0x245,0x245,71,0},
	{0x246,0x24E,1,2},
	{0x370,0x372,1,2},
	{0x376,0x376,1,0},
	{0x37F,0x37F,116,0},
	{0x386,0x386,38,0},
	{0x388,0x38A,37,1},
	{0x38C,0x38C,64,0},
	{0x38E,0x38F,63,1},
	{0x391,0x3A1,32,1},
	{0x3A3,0x3AB,32,1},
	{0x3CF,0x3CF,8,0},
	{0x3D8,0x3EE,1,2},
	{0x3F4,0x3F4,-60,0},
	{0x3F7,0x3F7,1,0},
	{0x3F9,0x3F9,-7,0},
	{0x3FA,0x3FA,1,0},
	{0x3FD,0x3FF,-130,1},
	{0x400,0x40F,80,1},
	{0x410,0x42F,32,1},
	{0x460,0x480,1,2},
	{0x48A,0x4BE,1,2},
	{0x4C0,0x4C0,15,0},
	{0x4C1,0x4CD,1,2},
	{0x4D0,0x52E,1,2},
	{0x531,0x556,48,1},
	{0x10A0,0x10C5,7264,1},
	{0x10C7,0x10C7,7264,0},
	{0x10CD,0x10CD,7264,0},
	{0x13A0,0x13EF,38864,1},
	{0x13F0,0x13F5,8,1},
	{0x1C89,0x1C89,1,0},
	{0x1C90,0x1CBA,-3008,1},
	{0x1CBD,0x1CBF,-3008,1},
	{0x1E00,0x1E94,1,2},
	{0x1E9E,0x1E9E,-7615,0},
	{0x1EA0,0x1EFE,1,2},
	{0x1F08,0x1F0F,-8,1},
	{0x1F18,0x1F1D,-8,1},
	{0x1F28,0x1F2F,-8,1},
	{0x1F38,0x1F3F,-8,1},
	{0x1F48,0x1F4D,-8,1},
	{0x1F59,0x1F5F,-8,2},
	{0x1F68,0x1F6F,-8,1},
	{0x1F88,0x1F8F,-8,1},
	{0x1F98,0x1F9F,-8,1},
	{0x1FA8,0x1FAF,-8,1},
	{0x1FB8,0x1FB9,-8,1},
	{0x1FBA,0x1FBB,-74,1},
	{0x1FBC,0x1FBC,-9,0},
	{0x1FC8,0x1FCB,-86,1},
	{0x1FCC,0x1FCC,-9,0},
	{0x1FD8,0x1FD9,-8,1},
	{0x1FDA,0x1FDB,-100,1},
	{0x1FE8,0x1FE9,-8,1},
	{0x1FEA,0x1FEB,-112,1},
	{0x1FEC,0x1FEC,-7,0},
	{0x1FF8,0x1FF9,-128,1},
	{0x1FFA,0x1FFB,-126,1},
	{0x1FFC,0x1FFC,-9,0},
	{0x2126,0x2126,-7517,0},
	{0x212A,0x212A,-8383,0},
	{0x212B,0x212B,-8262,0},
	{0x2132,0x2132,28,0},
	{0x2160,0x216F,16,1},
	{0x2183,0x2183,1,0},
	{0x24B6,0x24CF,26,1},
	{0x2C00,0x2C2F,48,1},
	{0x2C60,0x2C60,1,0},
	{0x2C62,0x2C62,-10743,0},
	{0x2C63,0x2C63,-3814,0},
	{0x2C64,0x2C64,-10727,0},
	{0x2C67,0x2C6B,1,2},
	{0x2C6D,0x2C6D,-10780,0},
	{0x2C6E,0x2C6E,-10749,0},
	{0x2C6F,0x2C6F,-10783,0},
	{0x2C70,0x2C70,-10782,0},
	{0x2C72,0x2C72,1,0},
	{0x2C75,0x2C75,1,0},
	{0x2C7E,0x2C7F,-10815,1},
	{0x2C80,0x2CE2,1,2},
	{0x2CEB,0x2CED,1,2},
	{0x2CF2,0x2CF2,1,0},
	{0xA640,0xA66C,1,2},
	{0xA680,0xA69A,1,2},
	{0xA722,0xA72E,1,2},
	{0xA732,0xA76E,1,2},
	{0xA779,0xA77B,1,2},
	{0xA77D,0xA77D,-35332,0},
	{0xA77E,0xA786,1,2},
	{0xA78B,0xA78B,1,0},
	{0xA78D,0xA78D,-42280,0},
	{0xA790,0xA792,1,2},
	{0xA796,0xA7A8,1,2},
	{0xA7AA,0xA7AA,-42308,0},
	{0xA7AB,0xA7AB,-42319,0},
	{0xA7AC,0xA7AC,-42315,0},
	{0xA7AD,0xA7AD,-42305,0},
	{0xA7AE,0xA7AE,-42308,0},
	{0xA7B0,0xA7B0,-42258,0},
	{0xA7B1,0xA7B1,-42282,0},
	{0xA7B2,0xA7B2,-42261,0},
	{0xA7B3,0xA7B3,928,0},
	{0xA7B4,0xA7C2,1,2},
	{0xA7C4,0xA7C4,-48,0},
	{0xA7C5,0xA7C5,-42307,0},
	{0xA7C6,0xA7C6,-35384,0},
	{0xA7C7,0xA7C9,1,2},
	{0xA7CB,0xA7CB,-42343,0},
	{0xA7CC,0xA7CC,1,0},
	{0xA7D0,0xA7D0,1,0},
	{0xA7D6,0xA7DA,1,2},
	{0xA7DC,0xA7DC,-42561,0},
	{0xA7F5,0xA7F5,1,0},
	{0xFF21,0xFF3A,32,1},
	{0x10400,0x10427,40,1},
	{0x104B0,0x104D3,40,1},
	{0x10570,0x1057A,39,1},
	{0x1057C,0x1058A,39,1},
	{0x1058C,0x10592,39,1},
	{0x10594,0x10595,39,1},
	{0x10C80,0x10CB2,64,1},
	{0x10D50,0x10D65,32,1},
	{0x118A0,0x118BF,32,1},
	{0x16E40,0x16E5F,32,1},
	{0x1E900,0x1E921,34,1},
}
local upperCaseMappings = {
	{0x61,0x7A,-32,1},
	{0xB5,0xB5,743,0},
	{0xE0,0xF6,-32,1},
	{0xF8,0xFE,-32,1},
	{0xFF,0xFF,121,0},
	{0x101,0x12F,-1,2},
	{0x131,0x131,-232,0},
	{0x133,0x137,-1,2},
	{0x13A,0x148,-1,2},
	{0x14B,0x177,-1,2},
	{0x17A,0x17E,-1,2},
	{0x17F,0x17F,-300,0},
	{0x180,0x180,195,0},
	{0x183,0x185,-1,2},
	{0x188,0x188,-1,0},
	{0x18C,0x18C,-1,0},
	{0x192,0x192,-1,0},
	{0x195,0x195,97,0},
	{0x199,0x199,-1,0},
	{0x19A,0x19A,163,0},
	{0x19B,0x19B,42561,0},
	{0x19E,0x19E,130,0},
	{0x1A1,0x1A5,-1,2},
	{0x1A8,0x1A8,-1,0},
	{0x1AD,0x1AD,-1,0},
	{0x1B0,0x1B0,-1,0},
	{0x1B4,0x1B6,-1,2},
	{0x1B9,0x1B9,-1,0},
	{0x1BD,0x1BD,-1,0},
	{0x1BF,0x1BF,56,0},
	{0x1C5,0x1C5,-1,0},
	{0x1C6,0x1C6,-2,0},
	{0x1C8,0x1C8,-1,0},
	{0x1C9,0x1C9,-2,0},
	{0x1CB,0x1CB,-1,0},
	{0x1CC,0x1CC,-2,0},
	{0x1CE,0x1DC,-1,2},
	{0x1DD,0x1DD,-79,0},
	{0x1DF,0x1EF,-1,2},
	{0x1F2,0x1F2,-1,0},
	{0x1F3,0x1F3,-2,0},
	{0x1F5,0x1F5,-1,0},
	{0x1F9,0x21F,-1,2},
	{0x223,0x233,-1,2},
	{0x23C,0x23C,-1,0},
	{0x23F,0x240,10815,1},
	{0x242,0x242,-1,0},
	{0x247,0x24F,-1,2},
	{0x250,0x250,10783,0},
	{0x251,0x251,10780,0},
	{0x252,0x252,10782,0},
	{0x253,0x253,-210,0},
	{0x254,0x254,-206,0},
	{0x256,0x257,-205,1},
	{0x259,0x259,-202,0},
	{0x25B,0x25B,-203,0},
	{0x25C,0x25C,42319,0},
	{0x260,0x260,-205,0},
	{0x261,0x261,42315,0},
	{0x263,0x263,-207,0},
	{0x264,0x264,42343,0},
	{0x265,0x265,42280,0},
	{0x266,0x266,42308,0},
	{0x268,0x268,-209,0},
	{0x269,0x269,-211,0},
	{0x26A,0x26A,42308,0},
	{0x26B,0x26B,10743,0},
	{0x26C,0x26C,42305,0},
	{0x26F,0x26F,-211,0},
	{0x271,0x271,10749,0},
	{0x272,0x272,-213,0},
	{0x275,0x275,-214,0},
	{0x27D,0x27D,10727,0},
	{0x280,0x280,-218,0},
	{0x282,0x282,42307,0},
	{0x283,0x283,-218,0},
	{0x287,0x287,42282,0},
	{0x288,0x288,-218,0},
	{0x289,0x289,-69,0},
	{0x28A,0x28B,-217,1},
	{0x28C,0x28C,-71,0},
	{0x292,0x292,-219,0},
	{0x29D,0x29D,42261,0},
	{0x29E,0x29E,42258,0},
	{0x345,0x345,84,0},
	{0x371,0x373,-1,2},
	{0x377,0x377,-1,0},
	{0x37B,0x37D,130,1},
	{0x3AC,0x3AC,-38,0},
	{0x3AD,0x3AF,-37,1},
	{0x3B1,0x3C1,-32,1},
	{0x3C2,0x3C2,-31,0},
	{0x3C3,0x3CB,-32,1},
	{0x3CC,0x3CC,-64,0},
	{0x3CD,0x3CE,-63,1},
	{0x3D0,0x3D0,-62,0},
	{0x3D1,0x3D1,-57,0},
	{0x3D5,0x3D5,-47,0},
	{0x3D6,0x3D6,-54,0},
	{0x3D7,0x3D7,-8,0},
	{0x3D9,0x3EF,-1,2},
	{0x3F0,0x3F0,-86,0},
	{0x3F1,0x3F1,-80,0},
	{0x3F2,0x3F2,7,0},
	{0x3F3,0x3F3,-116,0},
	{0x3F5,0x3F5,-96,0},
	{0x3F8,0x3F8,-1,0},
	{0x3FB,0x3FB,-1,0},
	{0x430,0x44F,-32,1},
	{0x450,0x45F,-80,1},
	{0x461,0x481,-1,2},
	{0x48B,0x4BF,-1,2},
	{0x4C2,0x4CE,-1,2},
	{0x4CF,0x4CF,-15,0},
	{0x4D1,0x52F,-1,2},
	{0x561,0x586,-48,1},
	{0x10D0,0x10FA,3008,1},
	{0x10FD,0x10FF,3008,1},
	{0x13F8,0x13FD,-8,1},
	{0x1C80,0x1C80,-6254,0},
	{0x1C81,0x1C81,-6253,0},
	{0x1C82,0x1C82,-6244,0},
	{0x1C83,0x1C84,-6242,1},
	{0x1C85,0x1C85,-6243,0},
	{0x1C86,0x1C86,-6236,0},
	{0x1C87,0x1C87,-6181,0},
	{0x1C88,0x1C88,35266,0},
	{0x1C8A,0x1C8A,-1,0},
	{0x1D79,0x1D79,35332,0},
	{0x1D7D,0x1D7D,3814,0},
	{0x1D8E,0x1D8E,35384,0},
	{0x1E01,0x1E95,-1,2},
	{0x1E9B,0x1E9B,-59,0},
	{0x1EA1,0x1EFF,-1,2},
	{0x1F00,0x1F07,8,1},
	{0x1F10,0x1F15,8,1},
	{0x1F20,0x1F27,8,1},
	{0x1F30,0x1F37,8,1},
	{0x1F40,0x1F45,8,1},
	{0x1F51,0x1F57,8,2},
	{0x1F60,0x1F67,8,1},
	{0x1F70,0x1F71,74,1},
	{0x1F72,0x1F75,86,1},
	{0x1F76,0x1F77,100,1},
	{0x1F78,0x1F79,128,1},
	{0x1F7A,0x1F7B,112,1},
	{0x1F7C,0x1F7D,126,1},
	{0x1FB0,0x1FB1,8,1},
	{0x1FBE,0x1FBE,-7205,0},
	{0x1FD0,0x1FD1,8,1},
	{0x1FE0,0x1FE1,8,1},
	{0x1FE5,0x1FE5,7,0},
	{0x214E,0x214E,-28,0},
	{0x2170,0x217F,-16,1},
	{0x2184,0x2184,-1,0},
	{0x24D0,0x24E9,-26,1},
	{0x2C30,0x2C5F,-48,1},
	{0x2C61,0x2C61,-1,0},
	{0x2C65,0x2C65,-10795,0},
	{0x2C66,0x2C66,-10792,0},
	{0x2C68,0x2C6C,-1,2},
	{0x2C73,0x2C73,-1,0},
	{0x2C76,0x2C76,-1,0},
	{0x2C81,0x2CE3,-1,2},
	{0x2CEC,0x2CEE,-1,2},
	{0x2CF3,0x2CF3,-1,0},
	{0x2D00,0x2D25,-7264,1},
	{0x2D27,0x2D27,-7264,0},
	{0x2D2D,0x2D2D,-7264,0},
	{0xA641,0xA66D,-1,2},
	{0xA681,0xA69B,-1,2},
	{0xA723,0xA72F,-1,2},
	{0xA733,0xA76F,-1,2},
	{0xA77A,0xA77C,-1,2},
	{0xA77F,0xA787,-1,2},
	{0xA78C,0xA78C,-1,0},
	{0xA791,0xA793,-1,2},
	{0xA794,0xA794,48,0},
	{0xA797,0xA7A9,-1,2},
	{0xA7B5,0xA7C3,-1,2},
	{0xA7C8,0xA7CA,-1,2},
	{0xA7CD,0xA7CD,-1,0},
	{0xA7D1,0xA7D1,-1,0},
	{0xA7D7,0xA7DB,-1,2},
	{0xA7F6,0xA7F6,-1,0},
	{0xAB53,0xAB53,-928,0},
	{0xAB70,0xABBF,-38864,1},
	{0xFF41,0xFF5A,-32,1},
	{0x10428,0x1044F,-40,1},
	{0x104D8,0x104FB,-40,1},
	{0x10597,0x105A1,-39,1},
	{0x105A3,0x105B1,-39,1},
	{0x105B3,0x105B9,-39,1},
	{0x105BB,0x105BC,-39,1},
	{0x10CC0,0x10CF2,-64,1},
	{0x10D70,0x10D85,-32,1},
	{0x118C0,0x118DF,-32,1},
	{0x16E60,0x16E7F,-32,1},
	{0x1E922,0x1E943,-34,1},
}

local function mappedCodepoint(codepoint, mappings)
	for _, mapping in ipairs(mappings) do
		if codepoint < mapping[1] then return nil end
		if codepoint <= mapping[2] then
			if mapping[4] == 0 or (codepoint - mapping[1]) % mapping[4] == 0 then return codepoint + mapping[3] end
			return nil
		end
	end
end

local function caseCodepoint(codepoint, rule)
	if rule == 'preserve' then return nil end
	if rule == 'lower-first' then return mappedCodepoint(codepoint, lowerCaseMappings) end
	return mappedCodepoint(codepoint, upperCaseMappings)
end

local whitespace = {
	[0x09]=true,[0x0A]=true,[0x0B]=true,[0x0C]=true,[0x0D]=true,[0x20]=true,[0x85]=true,
	[0xA0]=true,[0x1680]=true,[0x2028]=true,[0x2029]=true,[0x202F]=true,[0x205F]=true,[0x3000]=true,[0xFEFF]=true,
}
local function isWhitespace(codepoint)
	return whitespace[codepoint] or codepoint >= 0x2000 and codepoint <= 0x200A
end

local function charactersOf(text)
	local characters = {}
	for position, codepoint in utf8.codes(text) do
		local nextPosition = utf8.offset(text, 2, position) or (#text + 1)
		characters[#characters + 1] = {codepoint=codepoint, first=position, after=nextPosition}
	end
	return characters
end

local function trimUnicode(text)
	local characters = charactersOf(text)
	local first, last = 1, #characters
	while first <= last and isWhitespace(characters[first].codepoint) do first = first + 1 end
	while last >= first and isWhitespace(characters[last].codepoint) do last = last - 1 end
	if first > last then return '' end
	return text:sub(characters[first].first, characters[last].after - 1)
end

local closers = {
	[0x22]=true,[0x27]=true,[0x29]=true,[0x5D]=true,[0x7D]=true,[0xBB]=true,[0x2019]=true,
	[0x201D]=true,[0x203A]=true,[0x3009]=true,[0x300B]=true,[0x300D]=true,[0x300F]=true,
	[0x3011]=true,[0xFF09]=true,[0xFF3D]=true,[0xFF5D]=true,
}
local terminalPunctuation = {
	[0x21]=true,[0x2E]=true,[0x3F]=true,[0x2026]=true,[0x3002]=true,[0xFF01]=true,[0xFF1F]=true,[0x061F]=true,
}

local function applyFirstCase(text, rule)
	if rule == 'preserve' then return text end
	local characters = charactersOf(text)
	for _, character in ipairs(characters) do
		local converted = caseCodepoint(character.codepoint, rule)
		local isCased = caseCodepoint(character.codepoint, 'lower-first') ~= nil or caseCodepoint(character.codepoint, 'upper-first') ~= nil
		if isCased then
			if converted then
				return text:sub(1, character.first - 1) .. utf8.char(converted) .. text:sub(character.after)
			end
			return text
		end
	end
	return text
end

local function ensurePeriod(text)
	local characters = charactersOf(text)
	local index = #characters
	while index > 0 and closers[characters[index].codepoint] do index = index - 1 end
	if index > 0 and terminalPunctuation[characters[index].codepoint] then return text end
	local insertion = index < #characters and characters[index + 1].first or (#text + 1)
	return text:sub(1, insertion - 1) .. '.' .. text:sub(insertion)
end

local function formatMessageText(definition, rawText)
	local formatting = definition.formatting or {['case']='preserve',ending='preserve'}
	local text = trimUnicode(rawText)
	if text == '' then return text end
	text = applyFirstCase(text, formatting['case'])
	if formatting.ending == 'period' then text = ensurePeriod(text) end
	return text
end
Volia.Player.Chat.formatText = formatMessageText

local contract = Chat.Contract
local config = contract.limits
local State = Volia.Player.State
local Connection = Volia.ServiceClient.Server.PlayerConnection
local sequence = 0
local epoch = ('chat-%x-%x-%x'):format(os.time(), GetGameTimer(), math.random(1, 2147483646))
function Chat.displayName(characterId,firstName,lastName,gender,viewerId)
 return Volia.Player.Identity.visible({characterId=tostring(characterId),firstName=firstName,lastName=lastName,gender=gender},viewerId).label
end

local serverSessionId = epoch
local messageEvent = contract.messageEvent
local rollbackPolicy = contract.rollback
local rollbackStates, rollbackOrder, rollbackHead, rollbackCount = {}, {}, 1, 0
local function elapsedGameMilliseconds(now, startedAt)
	local elapsed = now - startedAt
	if elapsed < 0 then elapsed = elapsed + 4294967296 end
	return elapsed
end

local function pruneRollbackStates(now)
	while rollbackHead <= #rollbackOrder do
		local messageId = rollbackOrder[rollbackHead]
		local state = rollbackStates[messageId]
		if state and elapsedGameMilliseconds(now, state.createdAt) < rollbackPolicy.retentionSeconds * 1000
			and rollbackCount <= rollbackPolicy.maximumTrackedMessages then break end
		rollbackOrder[rollbackHead] = false
		rollbackHead = rollbackHead + 1
		if state then
			rollbackStates[messageId] = nil
			rollbackCount = rollbackCount - 1
		end
	end
	if rollbackHead > 256 and rollbackHead > #rollbackOrder / 2 then
		local compacted = {}
		for index = rollbackHead, #rollbackOrder do
			local messageId = rollbackOrder[index]
			if messageId and rollbackStates[messageId] then compacted[#compacted + 1] = messageId end
		end
		rollbackOrder, rollbackHead = compacted, 1
	end
end

local function retainRollbackState(messageId, characterId, definition, createdAt, allowRollback)
	local now = GetGameTimer()
	pruneRollbackStates(now)
	rollbackStates[messageId] = {
		authorCharacterId = characterId,
		type = definition.id,
		allowRollback = allowRollback,
		deliveryPolicy = definition.rollbackDelivery,
		recipients = definition.rollbackDelivery == 'recipients' and {} or nil,
		createdAt = createdAt,
		status = 'active',
	}
	rollbackOrder[#rollbackOrder + 1] = messageId
	rollbackCount = rollbackCount + 1
	pruneRollbackStates(now)
	return rollbackStates[messageId]
end
local function validIdentifier(value, maximumLength, allowColon)
	if type(value) ~= 'string' or #value < 1 or #value > maximumLength then return false end
	local pattern = allowColon and '^[%w:_%-]+$' or '^[%w_%-]+$'
	return value:match(pattern) ~= nil
end
local function selectedCharacter(player)
	local connection = Connection.get(player)
	if not connection then return nil end
	local selected = State.getSelectedCharacterId(player)
	for _, character in ipairs(connection.characters) do
		if character.id == selected and tonumber(character.status)==2 then return character end
	end
end
local function playing(player)
	local screen = Volia.UI.Screens.get(player)
	if not screen or screen.id ~= 'game' then return nil end
	return selectedCharacter(player)
end

local function ownAuthor(player, character)
	if not character then return nil end
	return {playerId=tonumber(player),displayName=Chat.displayName(character.id,character.firstName,character.lastName,character.gender,character.id)}
end

local function sendContext(player)
	local character = playing(player)
	TriggerClientEvent(contract.serverSession.event, player, character and tostring(character.id) or '', serverSessionId, ownAuthor(player, character))
end

AddEventHandler('volia:player:character:playing', function(player, characterId)
	if tonumber(player) then TriggerClientEvent(contract.serverSession.event, tonumber(player), tostring(characterId), serverSessionId, ownAuthor(player, selectedCharacter(player))) end
end)
AddEventHandler('volia:player:character:chat-context', function(player, characterId)
	if tonumber(player) then TriggerClientEvent(contract.serverSession.event, tonumber(player), characterId and tostring(characterId) or '', serverSessionId, characterId and ownAuthor(player, selectedCharacter(player)) or nil) end
end)
AddEventHandler('onResourceStart', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	SetTimeout(1000, function()
		for _, player in ipairs(GetPlayers()) do
			if playing(tonumber(player)) then sendContext(tonumber(player)) end
		end
	end)
end)

Volia.UI.Requests.register('chat-context', function(player, _, done)
	local character = playing(player)
	done({ok=true,characterId=character and tostring(character.id) or '',serverSessionId=serverSessionId,author=ownAuthor(player,character)})
end)

Volia.UI.Requests.register('chat-rollback', function(player, data, done, metadata)
	local character = playing(player)
	if not character then return done({ok=false,error='Відкат доступний лише під час гри.'}) end
	if type(data) ~= 'table' or not Chat.hasOnlyModelFields(data, 'rollbackRequest')
		or not Chat.hasRequiredModelFields(data, 'rollbackRequest') then
		return done({ok=false,error='Некоректний запит відкату.'})
	end
	if type(metadata) ~= 'table' or not validIdentifier(metadata.id, 96, true)
		or not validIdentifier(data.messageId, 96, true) then
		return done({ok=false,error='Некоректний ідентифікатор повідомлення.'})
	end
	if data.serverSessionId ~= serverSessionId or data.characterId ~= tostring(character.id) then
		return done({ok=false,unknown=true,error='Контекст персонажа або сесію чату змінено.'})
	end
	local now = GetGameTimer()
	pruneRollbackStates(now)
	local state = rollbackStates[data.messageId]
	if not state then return done({ok=false,error='Повідомлення недоступне для відкату.'}) end
	local definition = Chat.types[state.type]
	if not definition or not state.allowRollback or not definition.allowRollback then
		return done({ok=false,error='Відкат заборонено для цього типу повідомлення.'})
	end
	if state.authorCharacterId ~= tostring(character.id) then return done({ok=false,error='Можна відкотити лише власне повідомлення.'}) end
	if state.status ~= 'active' then return done({ok=false,error='Повідомлення вже відкочено.'}) end
	if elapsedGameMilliseconds(now, state.createdAt) > rollbackPolicy.windowSeconds * 1000 then
		return done({ok=false,error='Час для відкату минув.'})
	end

	local rolledBackAt = os.time() * 1000
	state.status = rollbackPolicy.status
	state.rolledBackAt = rolledBackAt
	local event = {
		messageId = data.messageId,
		status = rollbackPolicy.status,
		rolledBackAt = rolledBackAt,
		serverSessionId = serverSessionId,
	}
	if not Chat.hasOnlyModelFields(event, 'rollbackEvent') or not Chat.hasRequiredModelFields(event, 'rollbackEvent') then
		state.status = 'active'
		state.rolledBackAt = nil
		return done({ok=false,error='Не вдалося підготувати подію відкату.'})
	end
	if state.deliveryPolicy == 'global' then
		TriggerClientEvent(rollbackPolicy.event, -1, event)
	elseif state.deliveryPolicy == 'recipients' then
		for recipient, recipientCharacterId in pairs(state.recipients or {}) do
			local activeCharacter = playing(recipient)
			if activeCharacter and tostring(activeCharacter.id) == recipientCharacterId then
				TriggerClientEvent(rollbackPolicy.event, recipient, event)
			end
		end
	else
		state.status = 'active'
		state.rolledBackAt = nil
		return done({ok=false,error='Для цього типу не налаштовано доставку відкату.'})
	end
	done({
		ok = true,
		requestId = metadata.id,
		characterId = tostring(character.id),
		serverSessionId = serverSessionId,
		messageId = data.messageId,
		rolledBackAt = rolledBackAt,
	})
end)

local function sendMessage(player, data, done, metadata, trustedOutcome)
	if not trustedOutcome and Volia.Player.Actions and not Volia.Player.Actions.allows('chat',{player=player}) then return done({ok=false,error='Чат недоступний під час тяжкого поранення.'}) end
	local finish = done
	done = function(response)
		local valid = Chat.hasOnlyModelFields(response, 'acknowledgement')
			and type(response.ok) == 'boolean'
			and Chat.hasRequiredModelFields(response, response.ok and 'acknowledgementSuccess' or 'acknowledgementFailure')
		if valid and response.ok then
			local message = response.message
			local author = type(message) == 'table' and message.author or nil
			local definition = type(message) == 'table' and Chat.types[message.type] or nil
			local textValid, textLength = false, nil
			if type(message) == 'table' and type(message.text) == 'string' then textValid, textLength = pcall(utf8.len, message.text) end
			valid = response.requestId == metadata.id
				and response.characterId == tostring((playing(player) or {}).id)
				and response.serverSessionId == serverSessionId
				and Chat.hasOnlyModelFields(message, 'recipientMessage')
				and Chat.hasRequiredModelFields(message, 'recipientMessage')
				and validIdentifier(message.messageId, 96, true)
				and type(message.sequence) == 'number' and message.sequence >= 1 and message.sequence % 1 == 0
				and type(message.serverTime) == 'string' and message.serverTime:match('^%d%d:%d%d:%d%d$')
				and definition ~= nil and definition.source == 'player' and definition.send == true
				and textValid and textLength and textLength >= 1 and textLength <= config.maximumLength
				and type(message.metadata) == 'table' and Chat.hasValidMetadata(message.type, message.metadata)
				and Chat.hasOnlyModelFields(author, 'recipientAuthorSignature')
				and Chat.hasRequiredModelFields(author, 'recipientAuthorSignature')
				and type(author.playerId) == 'number' and author.playerId >= 0 and author.playerId % 1 == 0
				and type(author.displayName) == 'string' and #author.displayName >= 1 and #author.displayName <= 96
		elseif valid then
			if response.error ~= nil and type(response.error) ~= 'string' then valid = false end
			if response.errorCode ~= nil and response.errorCode ~= contract.errorCodes.rateLimited then valid = false end
			for _, field in ipairs({'unknown','pending','transportFailure','cancelled'}) do
				if response[field] ~= nil and type(response[field]) ~= 'boolean' then valid = false end
			end
		end
		if not valid then response = {ok=false,error='Не вдалося перевірити результат чату.'} end
		finish(response)
	end
	local character = playing(player)
	if not character then return done({ok=false,error='Чат доступний після входу в гру.'}) end
	if type(data) ~= 'table' then return done({ok=false,error='Некоректний запит чату.'}) end
	if not Chat.hasOnlyModelFields(data, 'request') or not Chat.hasRequiredModelFields(data, 'request') then
		return done({ok=false,error='Запит чату не відповідає спільному контракту.'})
	end
	if data.serverSessionId ~= serverSessionId then
		return done({ok=false,unknown=true,error='Сесію чату оновлено. Перевірте повідомлення та надішліть його повторно за потреби.'})
	end
	if type(metadata) ~= 'table' or not validIdentifier(metadata.id, 96, true) then
		return done({ok=false,error='Некоректний ідентифікатор повідомлення.'})
	end
	if not validIdentifier(tostring(character.id), 64, false) or type(data.characterId) ~= 'string' or data.characterId ~= tostring(character.id) then
		return done({ok=false,unknown=true,error='Персонаж змінився до надсилання повідомлення.'})
	end
	local definition = type(data.type)=='string' and Chat.types[data.type] or nil
	if not definition or definition.source ~= 'player' or definition.send ~= true or definition.routing ~= contract.routing.policy or type(data.text)~='string' or #data.text>Volia.UI.Contracts.transport.maximumPayloadBytes then
		return done({ok=false,error='Некоректне повідомлення чату.'})
	end
	local valid, rawLength = pcall(utf8.len, data.text)
	if not valid or not rawLength then
		return done({ok=false,error='Повідомлення містить некоректний текст.'})
	end
	local text = formatMessageText(definition, data.text)
	local formattedValid, length = pcall(utf8.len, text)
	local containsControl = false
	if formattedValid then
		for _, character in ipairs(charactersOf(text)) do
			if character.codepoint < 0x20 or character.codepoint >= 0x7F and character.codepoint <= 0x9F then
				containsControl = true
				break
			end
		end
	end
	if not formattedValid or not length or length<1 or length>config.maximumLength or containsControl then
		return done({ok=false,error='Повідомлення порожнє, задовге або містить недопустимі символи.'})
	end
	local ped=GetPlayerPed(player)
	if not ped or ped==0 or not DoesEntityExist(ped) then return done({ok=false,error='Персонаж ще не готовий до чату.'}) end
	if trustedOutcome == nil and not Volia.Cooldowns.take('chat:send', contract.rateLimit.burst, contract.rateLimit.messagesPerSecond, player) then
		return done({
			ok=false,
			error='Повідомлення надходять надто часто. Зачекайте трохи.',
			errorCode=contract.errorCodes.rateLimited,
		})
	end
	sequence=sequence+1
	local canonical={
		messageId=epoch..':'..sequence,
		sequence=sequence,
		serverTime=os.date('%H:%M:%S'),
		type=data.type,
		text=text,
		authorCharacterId=tostring(character.id),
		authorFirstName=character.firstName,
		authorLastName=character.lastName,
		authorGender=tonumber(character.gender),
		authorPlayerId=player,
		metadata=type(json.object) == 'function' and json.object() or {},
	}
	if trustedOutcome ~= nil then canonical.serverRoleplay = true end
	if not Chat.hasOnlyModelFields(canonical, 'serverCanonicalMessage')
		or not Chat.hasRequiredModelFields(canonical, 'serverCanonicalMessage') then
		return done({ok=false,error='Некоректна серверна модель повідомлення.'})
	end
	if definition.serverProcessing == 'try-outcome' then
		canonical.metadata.result=trustedOutcome or (math.random(100)<=((contract.try and contract.try.successChance) or 50) and 'success' or 'failure')
	end
	if not Chat.hasValidMetadata(definition.id, canonical.metadata) or not validIdentifier(canonical.messageId, 96, true)
		or canonical.sequence < 1 or type(canonical.serverTime) ~= 'string'
		or not canonical.serverTime:match('^%d%d:%d%d:%d%d$') then
		return done({ok=false,error='Некоректна серверна модель повідомлення.'})
	end
	local rollbackCreatedAt = GetGameTimer()
	local allowRollback = trustedOutcome == nil and definition.allowRollback
	local rollbackState = retainRollbackState(canonical.messageId, canonical.authorCharacterId, definition, rollbackCreatedAt, allowRollback)
	local origin=GetEntityCoords(ped)
	local bucket=GetPlayerRoutingBucket(player)
	local authorMessage
	for _, candidate in ipairs(GetPlayers()) do
		local recipient=tonumber(candidate)
		local target=recipient and GetPlayerPed(recipient) or 0
		local recipientCharacter=recipient and playing(recipient) or nil
		if recipient and recipientCharacter and GetPlayerRoutingBucket(recipient)==bucket and target~=0 and DoesEntityExist(target) then
			local position=GetEntityCoords(target)
			local distance=(position.x-origin.x)^2+(position.y-origin.y)^2+(position.z-origin.z)^2
			if distance<=contract.routing.radius^2 then
				local recipientCharacterId = tostring(recipientCharacter.id)
				if rollbackState.deliveryPolicy == 'recipients' then
					rollbackState.recipients[recipient] = recipientCharacterId
				end
				local displayName=Chat.displayName(canonical.authorCharacterId,canonical.authorFirstName,canonical.authorLastName,canonical.authorGender,recipientCharacter.id)
				local personalized={
					messageId=canonical.messageId,
					sequence=canonical.sequence,
					serverTime=canonical.serverTime,
					type=canonical.type,
					text=canonical.text,
					author={playerId=canonical.authorPlayerId,displayName=displayName},
					metadata=canonical.metadata,
					serverRoleplay=canonical.serverRoleplay,
					canRollback=allowRollback and recipientCharacterId == canonical.authorCharacterId,
					rollbackRemainingMs=math.max(0, rollbackPolicy.windowSeconds * 1000 - elapsedGameMilliseconds(GetGameTimer(), rollbackCreatedAt)),
					rollbackStatus='active',
				}
				local envelope = {
					recipientCharacterId=recipientCharacterId,
					serverSessionId=serverSessionId,
					message=personalized,
				}
				if tostring(recipientCharacter.id) == canonical.authorCharacterId then
					authorMessage=personalized
					if trustedOutcome == nil then envelope.requestId=metadata.id end
				end
				if not Chat.hasOnlyModelFields(personalized.author, 'recipientAuthorSignature')
					or not Chat.hasRequiredModelFields(personalized.author, 'recipientAuthorSignature')
					or not Chat.hasOnlyModelFields(personalized, 'recipientMessage')
					or not Chat.hasRequiredModelFields(personalized, 'recipientMessage')
					or not Chat.hasOnlyModelFields(envelope, 'recipientEnvelope')
					or not Chat.hasRequiredModelFields(envelope, 'recipientEnvelope') then
					return done({ok=false,error='Некоректна персоналізована модель повідомлення.'})
				end
				TriggerClientEvent(messageEvent, recipient, envelope)
			end
		end
	end
	if not authorMessage then
		local displayName=canonical.authorFirstName..' '..canonical.authorLastName
		authorMessage={messageId=canonical.messageId,sequence=canonical.sequence,serverTime=canonical.serverTime,type=canonical.type,
			text=canonical.text,author={playerId=canonical.authorPlayerId,displayName=displayName},metadata=canonical.metadata,serverRoleplay=canonical.serverRoleplay,
			canRollback=allowRollback,
			rollbackRemainingMs=math.max(0, rollbackPolicy.windowSeconds * 1000 - elapsedGameMilliseconds(GetGameTimer(), rollbackCreatedAt)),
			rollbackStatus='active'}
	end
	if not Chat.hasOnlyModelFields(authorMessage.author, 'recipientAuthorSignature')
		or not Chat.hasRequiredModelFields(authorMessage.author, 'recipientAuthorSignature')
		or not Chat.hasOnlyModelFields(authorMessage, 'recipientMessage')
		or not Chat.hasRequiredModelFields(authorMessage, 'recipientMessage') then
		return done({ok=false,error='Некоректна відповідь чату.'})
	end
	done({ok=true,requestId=metadata.id,characterId=tostring(character.id),serverSessionId=serverSessionId,message=authorMessage})
end
Volia.UI.Requests.register('chat-send', function(player, data, done, metadata)
	sendMessage(player, data, done, metadata)
end)

-- Internal server-only entry point: callers cannot choose the result through NUI.
-- The normal delivery path still owns identity, formatting, history and routing.
local internalActions, internalOrder, internalHead = {}, {}, 1
local internalRetention = 180000
local internalLimit = 4096
local function pruneInternalActions(now)
	while internalHead <= #internalOrder do
		local item = internalOrder[internalHead]
		if #internalOrder - internalHead < internalLimit and elapsedGameMilliseconds(now, item.createdAt) < internalRetention then break end
		if internalActions[item.key] == item then internalActions[item.key] = nil end
		internalOrder[internalHead] = false
		internalHead = internalHead + 1
	end
	if internalHead > 256 and internalHead > #internalOrder / 2 then
		local remaining = {}
		for index=internalHead,#internalOrder do remaining[#remaining+1] = internalOrder[index] end
		internalOrder, internalHead = remaining, 1
	end
end

-- A feature can provide a stable event ID to make retried server actions idempotent.
-- Both values are accepted only through this server API, never from chat NUI input.
function Chat.publishAction(player, kind, text, outcome, options)
	if kind ~= 'me' and kind ~= 'try' and kind ~= 'do' then return false end
	if kind == 'try' and outcome ~= 'success' and outcome ~= 'failure' then return false end
	if kind ~= 'try' and outcome ~= nil then return false end
	local character = playing(player)
	if not character then return false end
	local actionKey
	if options ~= nil then
		if type(options) ~= 'table' then return false end
		if options.feedback ~= nil and options.feedback ~= false and not Feedback.validate(options.feedback) then return false end
		if options.source ~= nil or options.id ~= nil then
			if not validIdentifier(options.source, 32, true) or not validIdentifier(options.id, 64, true) then return false end
			actionKey = ('%d:%s:%d:%s:%s'):format(#options.source, options.source, #options.id, options.id, tostring(character.id))
			pruneInternalActions(GetGameTimer())
			local previous = internalActions[actionKey]
			if previous then return previous.kind == kind and previous.text == text and previous.outcome == outcome end
		end
	end
	local acknowledged, feedbackId = false, nil
	local requestId = ('internal:%x:%x'):format(GetGameTimer(), sequence + 1)
	sendMessage(player, { type=kind, text=text, characterId=tostring(character.id), serverSessionId=serverSessionId }, function(response)
		acknowledged = response.ok == true
		feedbackId = acknowledged and response.message.messageId or nil
	end, {id=requestId}, kind == 'try' and outcome or 'internal')
	if acknowledged and actionKey then
		local entry = {key=actionKey, createdAt=GetGameTimer(), kind=kind, text=text, outcome=outcome}
		internalActions[actionKey] = entry
		internalOrder[#internalOrder+1] = entry
		pruneInternalActions(GetGameTimer())
	end
	if acknowledged then
		local feedback = options and options.feedback
		if feedback == nil and kind == 'try' and outcome == 'failure' then
			feedback = {type='error',title='Невдала дія',message=text}
		end
		if feedback then Feedback.publishIfHidden(player,tostring(character.id),feedbackId,feedback) end
	end
	return acknowledged
end

function Chat.notice(player, text, title, personalAction)
	-- Personal service notices also belong to the selected character while an operator tool is open.
	local character=selectedCharacter(player)
	if not character or type(text)~='string' or #text==0 then return false end
	sequence=sequence+1
	-- A zone notice may precede the gameplay-ready event during spawn or resource restart.
	TriggerClientEvent(contract.serverSession.event, player, tostring(character.id), serverSessionId, ownAuthor(player, character))
	TriggerClientEvent(contract.messageEvent,player,{
		recipientCharacterId=tostring(character.id),serverSessionId=serverSessionId,
		message={messageId=('system:%s:%s'):format(serverSessionId,sequence),sequence=sequence,
			serverTime=os.date('%H:%M:%S'),type='system',text=text,
			author=personalAction and ownAuthor(player,character) or {playerId=0,displayName=title or 'Система'},metadata=type(json.object)=='function' and json.object() or {},
			canRollback=false,rollbackRemainingMs=0,rollbackStatus='active'},
	})
	return true
end
