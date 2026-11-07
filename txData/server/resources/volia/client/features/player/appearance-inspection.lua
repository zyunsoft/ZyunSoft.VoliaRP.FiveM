-- On-demand inspection of the loaded game assets. Never applies a variation to a player.
local Appearance = Volia.Player.Appearance
local Catalog = {}
Volia.Player.AppearanceInspection = Catalog

local componentNames = {'head','mask','hair','torso','legs','bags','shoes','accessories','undershirt','armour','decals','tops'}
local anchorNames = {'head','eyes','ears','mouth','leftHand','rightHand','leftWrist','rightWrist','hip','leftFoot','rightFoot','phLeftHand','phRightHand'}

local function reader(checkpoint)
	local issues, seen, calls = {}, {}, 0
	local function issue(name, message)
		local key = name..':'..message
		if not seen[key] then seen[key]=true;issues[#issues+1]={native=name,message=message} end
	end
	local function call(name, ...)
		calls = calls+1
		checkpoint()
		local fn = _ENV[name]
		if type(fn)~='function' then issue(name,'unavailable');return end
		local ok,a,b,c = pcall(fn,...)
		if not ok then issue(name,'native failed');return end
		return a,b,c
	end
	local function count(name, ...)
		local value=call(name,...)
		if type(value)~='number' or value%1~=0 or value<0 or value>100000 then
			issue(name,'invalid count; section could not be enumerated');return 0
		end
		return value
	end
	return call, count, issues, function() return calls end, issue
end

local function variations(ped, slot, prop, call, count, options)
	local rows={}
	local drawableCount=count(prop and 'GetNumberOfPedPropDrawableVariations' or 'GetNumberOfPedDrawableVariations',ped,slot)
	for drawable=0,drawableCount-1 do
		local row={id=drawable,
			collection=call(prop and 'GetPedCollectionNameFromProp' or 'GetPedCollectionNameFromDrawable',ped,slot,drawable),
			localIndex=call(prop and 'GetPedCollectionLocalIndexFromProp' or 'GetPedCollectionLocalIndexFromDrawable',ped,slot,drawable),textures={}}
		for texture=0,count(prop and 'GetNumberOfPedPropTextureVariations' or 'GetNumberOfPedTextureVariations',ped,slot,drawable)-1 do
			local item={id=texture}
			if not options or options.hashes~=false then
				item.hash=call(prop and 'GetHashNameForProp' or 'GetHashNameForComponent',ped,slot,drawable,texture)
			end
			if not prop then item.valid=call('IsPedComponentVariationValid',ped,slot,drawable,texture) end
			row.textures[#row.textures+1]=item
		end
		rows[#rows+1]=row
	end
	return rows
end

function Catalog.variations(ped, slot, prop, checkpoint, options)
	local call, count, issues, calls = reader(checkpoint)
	local drawables = variations(ped, slot, prop, call, count, options)
	return {drawables=drawables, issues=issues, complete=#issues==0, nativeCalls=calls()}
end

function Catalog.collect(ped, tattooType, checkpoint)
	local call, count, issues, calls, issue = reader(checkpoint)
	local function palette(countName, rgbName)
		local rows={}
		for id=0,count(countName)-1 do
			local r,g,b=call(rgbName,id)
			for _,channel in ipairs({r,g,b}) do
				if type(channel)~='number' or channel<0 or channel>255 then issue(rgbName,'invalid RGB sample at '..id) end
			end
			if r==nil or g==nil or b==nil then issue(rgbName,'missing RGB sample at '..id) end
			rows[#rows+1]={id=id,red=r,green=g,blue=b}
		end
		return rows
	end
	local result={components={},props={},collections={},overlays={},heritage={},tattoos={},issues=issues,
		palettes={hair=palette('GetNumHairColors','GetPedHairRgbColor'),makeup=palette('GetNumMakeupColors','GetPedMakeupRgbColor')},
		contracts={faceFeatures={first=0,last=19,minimum=-1,maximum=1},headBlend={minimum=0,maximum=1,thirdParentSupported=true},
			opacity={minimum=0,maximum=1},componentPalette={first=0,last=3},hiddenOverlay=255,removedProp=-1,
			customHeadBlendPalette={setter='SetHeadBlendPaletteColor',getterAvailable=false,indexEnumerationAvailable=false},
			eyes={projectMinimum=0,projectMaximum=31,enumerationAvailable=false}},
		limits={
			'Facial features, blends and opacity are continuous ranges, not finite option catalogs.',
			'There is no native eye-color count; the eye range here describes the current project contract only.',
			'Tattoos enumerate the loaded tattoo shop catalog. Arbitrary custom decoration hashes and animation dictionaries have no global enumeration API.',
			'Individual clothing variants are enumerated; validity of every combined outfit is not implied.',
		}}
	for id=0,count('GetPedCollectionsCount',ped)-1 do
		result.collections[#result.collections+1]={id=id,name=call('GetPedCollectionName',ped,id)}
	end
	for slot,name in ipairs(componentNames) do result.components[#result.components+1]={id=slot-1,name=name,drawables=variations(ped,slot-1,false,call,count)} end
	for slot,name in ipairs(anchorNames) do result.props[#result.props+1]={id=slot-1,name=name,drawables=variations(ped,slot-1,true,call,count)} end
	for _,overlay in ipairs(Appearance.inspectOverlays(ped,function()end)) do
		result.overlays[#result.overlays+1]={id=overlay.id,group=overlay.group,palette=overlay.expected.palette,
			first=0,count=count('GetPedHeadOverlayNum',overlay.id),hidden=255}
	end
	for kind=0,3 do
		result.heritage[#result.heritage+1]={type=kind,first=call('GetPedHeadBlendFirstIndex',kind),count=count('GetPedHeadBlendNumHeads',kind)}
	end
	for id=0,count('GetNumTattooShopDlcItems',tattooType)-1 do
		checkpoint()
		-- Native output uses 8-byte aligned fields. The official Lua example reserves 23 slots.
		local buffer=string.rep('\0',184)
		local ok,found=pcall(Citizen.InvokeNative,0xFF56381874F82086,tattooType,id,buffer)
		if ok and (found==true or found==1) then
			local label=buffer:sub(57):match('^[^%z]*')
			local row={id=id,lockHash=string.unpack('<I4',buffer,1),index=string.unpack('<i4',buffer,9),
				collection=string.unpack('<I4',buffer,17),overlay=string.unpack('<I4',buffer,25),
				price=string.unpack('<i4',buffer,33),facing=string.unpack('<i4',buffer,41),
				updateGroup=string.unpack('<i4',buffer,49),label=label}
			row.zone=call('GetPedDecorationZoneFromHashes',row.collection,row.overlay)
			row.text=call('GetLabelText',label)
			result.tattoos[#result.tattoos+1]=row
		else issue('GetTattooShopDlcItemData','item '..id..' unavailable') end
	end
	result.complete=#issues==0
	result.nativeCalls=calls()
	result.summary={collections=#result.collections,components=#result.components,propAnchors=#result.props,overlays=#result.overlays,
		hairColors=#result.palettes.hair,makeupColors=#result.palettes.makeup,tattoos=#result.tattoos,drawables=0,textures=0}
	for _,slots in ipairs({result.components,result.props}) do
		for _,slot in ipairs(slots) do
			result.summary.drawables=result.summary.drawables+#slot.drawables
			for _,drawable in ipairs(slot.drawables) do result.summary.textures=result.summary.textures+#drawable.textures end
		end
	end
	return result
end

function Catalog.snapshot(ped)
	local function selected(key)return Volia.Player.State.getPlayer(GetPlayerServerId(PlayerId()),key)end
	local result={components={},props={},features={},unavailable={},overlays=Appearance.inspectOverlays(ped,function(key)
		return selected(key)
	end)}
	local function read(name,...)
		if type(_ENV[name])~='function' then result.unavailable[#result.unavailable+1]=name;return end
		local ok,value=pcall(_ENV[name],...)
		if ok then return value end
		result.unavailable[#result.unavailable+1]=name
	end
	for _,overlay in ipairs(result.overlays) do
		if not overlay.actual or not overlay.actual.available then
			result.unavailable[#result.unavailable+1]='GetPedHeadOverlayData:'..overlay.id
		end
	end
	for slot=0,11 do result.components[#result.components+1]={id=slot,drawable=read('GetPedDrawableVariation',ped,slot),texture=read('GetPedTextureVariation',ped,slot),palette=read('GetPedPaletteVariation',ped,slot)} end
	for slot=0,12 do result.props[#result.props+1]={id=slot,drawable=read('GetPedPropIndex',ped,slot),texture=read('GetPedPropTextureIndex',ped,slot)} end
	for id=0,19 do result.features[#result.features+1]={id=id,value=read('GetPedFaceFeature',ped,id)} end
	result.model=read('GetEntityModel',ped)
	result.hair={primary=read('GetPedHairColor',ped),secondary=read('GetPedHairHighlightColor',ped),expected=selected('player:character:appearance:hair')}
	result.expectedFace=selected('player:character:appearance:face')
	result.expectedTattoos=selected('player:character:appearance:tattoos')
	result.eyes=read('GetPedEyeColor',ped)
	result.effects={scale=read('GetPedScale',ped),sweat=read('GetPedSweat',ped),wetness=read('GetPedWetness',ped),wetnessHeight=read('GetPedWetnessHeight',ped),
		environment=read('GetPedEnveffScale',ped),alpha=read('GetEntityAlpha',ped),visible=read('IsEntityVisible',ped),wearingHelmet=read('IsPedWearingHelmet',ped)}
	-- GET_PED_DECORATIONS is deprecated. Keep selected tattoo codes explicitly separate
	-- from a native snapshot; the available tattoo catalog is still fully enumerated above.
	result.decorationSnapshot={available=false,reason='Deprecated native is not queried; expectedTattoos contains the replicated selection'}
	local buffer=string.rep('\0',80)
	local ok,found=pcall(Citizen.InvokeNative,0x2746BD9D88C5C5D0,ped,buffer)
	if ok and (found==true or found==1) then
		result.headBlend={shapeFirst=string.unpack('<i4',buffer,1),shapeSecond=string.unpack('<i4',buffer,9),shapeThird=string.unpack('<i4',buffer,17),
			skinFirst=string.unpack('<i4',buffer,25),skinSecond=string.unpack('<i4',buffer,33),skinThird=string.unpack('<i4',buffer,41),
			shapeMix=string.unpack('<f',buffer,49),skinMix=string.unpack('<f',buffer,57),thirdMix=string.unpack('<f',buffer,65)}
	else result.unavailable[#result.unavailable+1]='GetPedHeadBlendData' end
	result.complete=#result.unavailable==0
	return result
end
