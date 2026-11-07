Volia = { Player = {}, Logger = { debug = function() end, info = function() end, warn = function() end, error = error } }
json = {
	encode = function()
		return '{}'
	end,
}
local component, overlays, colors = 0, {}, {}
local root = 'txData/server/resources/volia/'
GetPedDrawableVariation = function()
	return component
end
GetPedTextureVariation = function()
	return 0
end
SetPedComponentVariation = function(_, id, value)
	assert(id == 2)
	component = value
end
GetNumberOfPedDrawableVariations = function()
	return 4
end
GetNumberOfPedCollectionDrawableVariations = function(_, _, name)
	return name == '' and 2 or (name == 'mp_f_lowrider_01' or name == 'female_dlc') and 2 or 0
end
SetPedCollectionComponentVariation = function(_, id, name, index)
	assert(id == 2)
	component = name .. ':' .. index
end
SetPedHairColor = function(_, primary, secondary)
	colors = { primary, secondary }
end
GetNumHairColors = function()
	return 1
end
GetNumMakeupColors = function()
	return 1
end
GetPedHairRgbColor = function()
	return 12, 34, 56
end
GetPedMakeupRgbColor = function()
	return 65, 43, 21
end
GetNumHeadOverlayValues = function()
	return 4
end
SetPedHeadOverlay = function(_, id, style, opacity)
	overlays[id] = { style, opacity }
end
local overlayColors={}
SetPedHeadOverlayColor = function(_,id,palette,primary,secondary)
 assert((palette==1 or palette==2) and type(primary)=='number' and type(secondary)=='number')
 overlayColors[id]={palette,primary,secondary}
end
GetEntityModel = function()
	return 'mp_f_freemode_01'
end
GetHashKey = function(value)
	return value
end
GetPedCollectionNameFromDrawable = function(_, _, index)
	return index < 2 and '' or 'mp_f_lowrider_01'
end
GetPedCollectionLocalIndexFromDrawable = function(_, _, index)
	return index % 2
end
local sharedPaths
for _, name in ipairs({
	'node_version',
	'fx_version',
	'game',
	'author',
	'description',
	'version',
	'dependencies',
	'server_scripts',
	'client_scripts',
	'files',
	'ui_page',
}) do
	_G[name] = function() end
end
shared_scripts = function(paths)
	sharedPaths = paths
end
dofile(root .. 'fxmanifest.lua')
dofile('tools/tests/ui-contracts.lua')(_G)
for _, path in ipairs(sharedPaths) do
	if path == 'shared/player/photo-studio.lua' then
		dofile('tests/lua/photo-studio-definitions-fixture.lua')(_G)
	elseif path ~= 'shared/ui/contracts.lua' and path ~= 'shared/player/chat-contract.lua' then
		dofile(root .. path)
	end
end
assert(Volia.Player.AppearanceCatalog, 'The manifest must initialize the appearance contract before clients')
Volia.Logger = { debug = function() end, info = function() end, warn = function() end, error = error }
dofile(root .. 'client/features/player/appearance.lua')
local appearance = Volia.Player.Appearance
appearance.captureDefaultHair('mp_f_freemode_01', 1)
local hair = { appearanceHairCode = 'native:3', appearanceHairPrimaryColorCode = 4, appearanceHairHighlightColorCode = 7 }
assert(appearance.applyHair(hair, 'mp_f_freemode_01', 1))
assert(component == 3, 'Native hairstyle must not be overwritten by base hair')
assert(colors[1] == 4 and colors[2] == 7)
hair.appearanceHairCode = 'gta:female_dlc:1'
assert(appearance.applyHair(hair, 'mp_f_freemode_01', 1))
assert(component == 'female_dlc:1')
hair.appearanceHairCode = 'base'
assert(appearance.applyHair(hair, 'mp_f_freemode_01', 1) and component == 0)
assert(appearance.applyOverlay('eyebrows', { appearanceEyebrowsCode = 'native:0', appearanceEyebrowsOpacity = 1 }, 2, 1))
assert(overlays[2][1] == 0 and overlays[2][2] == 1, 'First eyebrow style must be visible')
assert(appearance.applyOverlay('beard', { appearanceBeardCode = 'native:2', appearanceBeardOpacity = 1 }, 1, 1))
assert(overlays[1][1] == 2 and overlays[1][2] == 1)
assert(appearance.applyOverlay('beard', { appearanceBeardCode = 'native:2', appearanceBeardOpacity = 1 }, 2, 1))
assert(overlays[1][1] == 255, 'Female model must not receive beard')
assert(
	appearance.applyOverlay('skinBodyBlemish', { appearanceSkinBodyBlemishCode = 'native:1', appearanceSkinBodyBlemishOpacity = 1 }, 1, 1)
)
assert(appearance.applyOverlay('skinAddBodyBlemishes', nil, 1, 1))
assert(overlays[11][1] == 1 and overlays[12][1] == 255, 'Additional body details must not erase body blemishes')
local catalogs = appearance.getStandardCatalogs('mp_f_freemode_01', 1, 2)
assert(#catalogs.colorPalettes.hair == 1 and catalogs.colorPalettes.hair[1].red == 12)
assert(#catalogs.colorPalettes.makeup == 1 and catalogs.colorPalettes.makeup[1].blue == 21)
assert(#catalogs.hair == 4 and catalogs.hair[1].value == 'gta:base:0' and catalogs.hair[4].value == 'gta:mp_f_lowrider_01:1')
assert(#catalogs.eyebrows == 5 and #catalogs.beard == 1 and #catalogs.skinAddBodyBlemishes == 5)
for _, options in pairs(catalogs) do
	if type(options) == 'table' and options[1] ~= nil then
		for _, option in ipairs(options) do
			assert(option.kind == 'standard', 'Every item in the standard catalog must be explicitly classified')
		end
	end
end
GetPedCollectionNameFromDrawable = function(_, _, index)
	return index < 2 and '' or 'custom_hair_pack'
end
local standardOnlyCatalog = appearance.getStandardCatalogs('mp_f_freemode_01', 1, 2)
assert(#standardOnlyCatalog.hair == 2, 'Unregistered custom collections must not enter the standard hair catalog')
assert(standardOnlyCatalog.hair[2].value == 'gta:base:1')
GetPedCollectionNameFromDrawable = function(_, _, index)
	return index < 2 and '' or 'mp_f_lowrider_01'
end
local seenHair, appliedHair = {}, {}
for _, option in ipairs(catalogs.hair) do
	assert(not seenHair[option.value], 'Duplicate hairstyle code in the catalog')
	seenHair[option.value] = true
	local collection, index = Volia.Player.AppearanceCatalog.parseHairCode(option.value)
	hair.appearanceHairCode = option.value
	assert(appearance.applyHair(hair, 'mp_f_freemode_01', 1))
	assert(component == collection .. ':' .. index, 'Catalog selection must apply its own collection and local index')
	assert(not appliedHair[component], 'Different catalog choices must not apply the same variation')
	appliedHair[component] = true
end
local seenOverlays = {}
for _, option in ipairs(catalogs.eyebrows) do
	assert(not seenOverlays[option.value], 'Duplicate eyebrow style code')
	seenOverlays[option.value] = true
	assert(appearance.applyOverlay('eyebrows', { appearanceEyebrowsCode = option.value, appearanceEyebrowsOpacity = 1 }, 2, 1))
	assert(overlays[2][1] == tonumber(option.value:match('^native:(%d+)$')), 'Each eyebrow choice must apply its own native style')
end

assert(Volia.Player.AppearanceCatalog.parseHairCode('gta:base:0') == '')
assert(Volia.Player.AppearanceCatalog.parseHairCode('gta:x:-1') == nil)
assert(Volia.Player.AppearanceCatalog.parseHairCode('gta:x:9999') == nil)
print(
	'PASS: native/collection hairstyles, base reset, colors, eyebrows, male/female beards, separate body detail layers, complete model catalogs'
)

local activeModel, duplicateStart, drawableCount = 'mp_m_freemode_01', 37, 59
GetEntityModel = function()
	return activeModel
end
GetNumberOfPedDrawableVariations = function()
	return drawableCount
end
GetPedCollectionNameFromDrawable = function(_, _, drawable)
	return drawable < duplicateStart and '' or (activeModel == 'mp_m_freemode_01' and 'mp_m_gunrunning_hair_01' or 'mp_f_gunrunning_hair_01')
end
GetPedCollectionLocalIndexFromDrawable = function(_, _, drawable)
	return drawable < duplicateStart and drawable or drawable - duplicateStart
end
component = 0
appearance.captureDefaultHair(activeModel, 1)
local uniqueMale = appearance.getStandardCatalogs(activeModel, 1, 1)
assert(#uniqueMale.hair == 37, 'Repeated male Gunrunning silhouettes must be hidden')
assert(uniqueMale.hair[4].value == 'gta:base:3')
assert(uniqueMale.hair[4].aliases[1] == 'gta:mp_m_gunrunning_hair_01:2')
assert(uniqueMale.hair[4].aliases[2] == 'native:39', 'Saved hairstyle 40 must resolve to hairstyle 4')
activeModel, duplicateStart, drawableCount = 'mp_f_freemode_01', 39, 76
component = 0
appearance.captureDefaultHair(activeModel, 1)
local uniqueFemale = appearance.getStandardCatalogs(activeModel, 1, 2)
assert(#uniqueFemale.hair == 51, 'Known repeated female silhouettes must be hidden; new styles must stay')
assert(Volia.Player.AppearanceCatalog.canonicalHairDrawable(activeModel, 55, 'mp_f_gunrunning_hair_01') == 17)
assert(Volia.Player.AppearanceCatalog.canonicalHairDrawable(activeModel, 75, 'mp_f_gunrunning_hair_01') == 38)
assert(
	Volia.Player.AppearanceCatalog.canonicalHairDrawable(activeModel, 55, 'custom_hair') == 55,
	'A custom collection must never be filtered using official drawable pairs'
)
print('PASS: curated male/female hair silhouettes, saved aliases and custom collection isolation')

drawableCount = 3
duplicateStart = 99
for _, definition in ipairs({
	{ model = 'mp_m_freemode_01', gender = 1, collection = 'Male_Heist' },
	{ model = 'mp_f_freemode_01', gender = 2, collection = 'Female_Heist' },
}) do
	activeModel = definition.model
	GetPedCollectionNameFromDrawable = function(_, _, drawable)
		return drawable == 2 and definition.collection or ''
	end
	GetPedCollectionLocalIndexFromDrawable = function(_, _, drawable)
		return drawable
	end
	component = 0
	appearance.captureDefaultHair(activeModel, 1)
	local filteredCatalog = appearance.getStandardCatalogs(activeModel, 1, definition.gender)
	assert(#filteredCatalog.hair == 2, 'The heist headgear style must be omitted from both gender catalogs')
	for _, option in ipairs(filteredCatalog.hair) do
		assert(not option.value:find(definition.collection, 1, true), 'The unwanted heist style must not be selectable')
	end
end
print('PASS: unwanted Male_Heist and Female_Heist hairstyles are excluded from runtime catalogs')

for _,data in ipairs({
 {'beard','appearanceBeardCode','appearanceBeardColorCode','appearanceBeardSecondaryColorCode',1,1},
 {'eyebrows','appearanceEyebrowsCode','appearanceEyebrowsColorCode','appearanceEyebrowsSecondaryColorCode',2,1},
 {'makeup','appearanceMakeupCode','appearanceMakeupColorCode','appearanceMakeupSecondaryColorCode',4,1},
 {'chestHair','appearanceChestHairCode','appearanceChestHairColorCode','appearanceChestHairSecondaryColorCode',10,1},
}) do
 assert(appearance.applyOverlay(data[1],{[data[2]]='native:0'},1,1))
 local c=overlayColors[data[5]];assert(c[1]==data[6] and c[2]==0 and c[3]==0,'Missing colours must replicate with an explicit palette and black indices')
end
print('PASS: overlay palettes and explicit primary/secondary defaults')

assert(appearance.applyHair({appearanceHairCode='base'},'mp_f_freemode_01',1))
assert(colors[1]==0 and colors[2]==0,'Default hair colours must never be nil native arguments')

-- Explicit primary/secondary values survive the normal apply path, including zero.
GetNumHairColors=function()return 64 end
GetNumMakeupColors=function()return 64 end
assert(appearance.applyOverlay('beard',{appearanceBeardCode='native:0',appearanceBeardColorCode=7,appearanceBeardSecondaryColorCode=12,appearanceBeardOpacity=.6},1,88))
assert(overlayColors[1][1]==1 and overlayColors[1][2]==7 and overlayColors[1][3]==12,'Both saved colours must be applied unchanged')
assert(appearance.applyOverlay('eyebrows',{appearanceEyebrowsCode='native:0',appearanceEyebrowsColorCode=7,appearanceEyebrowsSecondaryColorCode=0},1,88))
assert(overlayColors[2][2]==7 and overlayColors[2][3]==0,'A valid secondary zero must not be replaced by the primary colour')
assert(appearance.applyOverlay('beard',{appearanceBeardCode='native:0',appearanceBeardColorCode=7},1,88))
assert(overlayColors[1][2]==7 and overlayColors[1][3]==7,'Incomplete native input uses the primary colour as a safe secondary')
assert(appearance.applyOverlay('beard',{appearanceBeardCode='native:0',appearanceBeardColorCode=-1,appearanceBeardSecondaryColorCode=64},1,88))
assert(overlayColors[1][2]==0 and overlayColors[1][3]==0,'Invalid native indices must never be passed through')
print('PASS: normal overlay application preserves explicit primary/secondary colours and validates native arguments')

local selection={appearanceBeardCode='native:0',appearanceBeardColorCode=0,appearanceBeardSecondaryColorCode=0}
IsGameEnhancedVersion=function()return true end
assert(appearance.applyOverlay('beard',selection,1,88))
assert(overlayColors[1][2]==0 and overlayColors[1][3]==0,'Native colour zero must not be silently substituted on Enhanced')
assert(selection.appearanceBeardColorCode==0 and selection.appearanceBeardSecondaryColorCode==0)
print('PASS: game palette values are preserved on Enhanced without a native colour substitution')

local writesBeforeInspection=overlayColors[1]
GetPedHeadOverlayData=function(ped,id)
	assert(ped==88)
	return true,3,1,7,12,.6
end
local rows=appearance.inspectOverlays(88,function(key)
	if key=='player:character:appearance:beard' then
		return {appearanceBeardCode='native:3',appearanceBeardColorCode=7,appearanceBeardSecondaryColorCode=12,appearanceBeardOpacity=.6}
	end
end)
assert(#rows==13)
local beard
for _,row in ipairs(rows)do if row.group=='beard' then beard=row end end
assert(beard.expected.primary==7 and beard.expected.secondary==12 and beard.actual.available)
assert(beard.actual.style==3 and beard.actual.primary==7 and beard.actual.secondary==12 and beard.actual.opacity==.6)
assert(overlayColors[1]==writesBeforeInspection,'Inspecting overlays must never change them')
print('PASS: read-only desired/native overlay comparison includes every layer and both colour channels')
