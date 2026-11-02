-- Explicit local diagnostics: no background polling, mutations or server requests.
local State, Appearance = Volia.Player.State, Volia.Player.Appearance
local function output(section, value)
	print(('[Volia appearance] %s %s'):format(section, json.encode(value)))
end
local unavailable = {}
local function native(name, ...)
	local fn = _ENV[name]
	if type(fn) ~= 'function' then unavailable[name]=true;return end
	local ok, a, b, c = pcall(fn, ...)
	if not ok then unavailable[name]=true;return end
	return a, b, c
end
local function header()
	unavailable = {}
	output('game', {build=native('GetGameBuildNumber'), enhanced=native('IsGameEnhancedVersion')})
end
local function subject(index)
	local ped = GetPlayerPed(index)
	if ped==0 or not DoesEntityExist(ped)then return end
	local id = GetPlayerServerId(index)
	local function read(key)return State.getPlayer(id,key)end
	local wantedHair = read('player:character:appearance:hair')
	output('subject',{serverId=id,localPlayer=index==PlayerId(),model=native('GetEntityModel',ped),headBlendReady=native('HasPedHeadBlendFinished',ped),
		hair={expected=wantedHair,primary=native('GetPedHairColor',ped),secondary=native('GetPedHairHighlightColor',ped)},eyes=native('GetPedEyeColor',ped)})
	for _,row in ipairs(Appearance.inspectOverlays(ped,read))do row.serverId=id;output('overlay',row)end
	local features={}
	for feature=0,19 do features[#features+1]={feature,native('GetPedFaceFeature',ped,feature)}end
	output('face',{serverId=id,features=features})
end
RegisterNetEvent('volia:operator:appearance-inspect',function()
	if source~=65535 then return end
	header()
	subject(PlayerId())
	local others={}
	for _,index in ipairs(GetActivePlayers())do if index~=PlayerId()then others[#others+1]=index end end
	table.sort(others,function(a,b)return GetPlayerServerId(a)<GetPlayerServerId(b)end)
	for number=1,math.min(#others,3)do subject(others[number])end
	if #others>3 then output('truncated',{section='players',count=#others,limit=3})end
	local missing={};for name in pairs(unavailable)do missing[#missing+1]=name end;table.sort(missing)
	if #missing>0 then output('unavailable',missing)end
end)
