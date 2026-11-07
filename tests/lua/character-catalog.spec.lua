local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local existingCatalog={sentinel=true}
e.Volia.Player.AppearanceCatalog=existingCatalog
e.Volia.Player.State={getPlayer=function()end}
e.PlayerId=function()return 0 end
e.GetPlayerServerId=function()return 1 end
e.Volia.Player.Appearance={inspectOverlays=function()
	local rows={}
	for id=0,12 do rows[#rows+1]={id=id,group='overlay'..id,expected={palette=1}} end
	return rows
end}
e.GetNumHairColors=function()return 66 end
e.GetNumMakeupColors=function()return 67 end
e.GetPedHairRgbColor=function(id)return id,1,2 end
e.GetPedMakeupRgbColor=function(id)return 1,id,2 end
e.GetPedCollectionsCount=function()return 2 end
e.GetPedCollectionName=function(_,id)return id==0 and '' or 'customDlc' end
e.GetNumberOfPedDrawableVariations=function(_,slot)return slot==11 and 3 or 1 end
e.GetNumberOfPedPropDrawableVariations=function(_,slot)return slot==12 and 2 or 1 end
e.GetNumberOfPedTextureVariations=function(_,_,id)return id+1 end
e.GetNumberOfPedPropTextureVariations=e.GetNumberOfPedTextureVariations
e.GetPedCollectionNameFromDrawable=function(_,_,id)return id>0 and 'customDlc' or '' end
e.GetPedCollectionNameFromProp=e.GetPedCollectionNameFromDrawable
e.GetPedCollectionLocalIndexFromDrawable=function(_,_,id)return id end
e.GetPedCollectionLocalIndexFromProp=e.GetPedCollectionLocalIndexFromDrawable
e.GetHashNameForComponent=function(_,slot,drawable,texture)return slot*100+drawable*10+texture end
e.GetHashNameForProp=e.GetHashNameForComponent
e.IsPedComponentVariationValid=function(_,_,drawable,texture)return drawable~=2 or texture~=1 end
e.GetPedHeadOverlayNum=function(id)return id+1 end
e.GetPedHeadBlendFirstIndex=function(kind)return kind*50 end
e.GetPedHeadBlendNumHeads=function()return 50 end
e.GetNumTattooShopDlcItems=function()return 3 end
e.GetPedDecorationZoneFromHashes=function()return 0 end
e.GetLabelText=function(label)return label end
e.Citizen.InvokeNative=function(hash,_,_,buffer)
	assert(hash==0xFF56381874F82086 and #buffer==184,'Tattoo native receives a complete aligned output buffer')
	return true
end
r.load('client/features/player/appearance-inspection.lua')
assert(e.Volia.Player.AppearanceCatalog==existingCatalog,'Inspection never replaces the shared gameplay catalog')
local checkpoints=0
local collected=e.Volia.Player.AppearanceInspection.collect(100,3,function()checkpoints=checkpoints+1 end)
assert(collected.complete and checkpoints>100)
assert(#collected.components==12 and #collected.props==13 and #collected.overlays==13)
assert(#collected.palettes.hair==66 and collected.palettes.hair[66].id==65,'Native palette counts, including values beyond current service limits, are preserved')
assert(#collected.palettes.makeup==67 and #collected.tattoos==3 and collected.tattoos[3].id==2)
local final=collected.components[12].drawables[3]
assert(final.id==2 and final.collection=='customDlc' and final.textures[3].id==2,'Every drawable and texture including custom collections is included')
assert(final.textures[3].hash==1122,'The complete export retains texture hashes')
assert(final.textures[2].valid==false,'Invalid individual variants are reported rather than silently dropped')
assert(#collected.props[13].drawables==2 and collected.heritage[4].first==150)
e.GetNumHairColors=nil
local partial=e.Volia.Player.AppearanceInspection.collect(100,3,function()end)
assert(not partial.complete and #partial.issues>0,'Unavailable APIs explicitly mark a partial export')
e.GetNumHairColors=function()return 1 end
e.GetPedHairRgbColor=function()return 999,0,0 end
local invalidPalette=e.Volia.Player.AppearanceInspection.collect(100,3,function()end)
assert(not invalidPalette.complete and #invalidPalette.issues>0,'Shared native readers preserve validation of malformed palette samples')

local deprecatedCalls=0
e.GetPedDecorations=function()deprecatedCalls=deprecatedCalls+1;return {}end
local snapshot=e.Volia.Player.AppearanceInspection.snapshot(100)
assert(deprecatedCalls==0 and snapshot.decorationSnapshot.available==false,'Inspection must not invoke the deprecated decoration getter or fabricate a replacement snapshot')

-- Export orchestration uses isolated, local scratch peds and always releases them.
local deleted,released,created,encoded,latent={},{},{},nil,{}
local alive={}
e.PlayerPedId=function()return 10 end
e.GetGameBuildNumber=function()return 1234 end
e.GetEntityCoords=function()return {x=1,y=2,z=3} end
e.GetHashKey=function(name)return name end
e.RequestModel=function()end
e.HasModelLoaded=function()return true end
e.CreatePed=function(_,model,_,_,_,_,networked,scriptHost)
	assert(not networked and not scriptHost)
	local ped=100+#created;created[#created+1]={ped=ped,model=model};alive[ped]=true;return ped
end
e.DoesEntityExist=function(ped)return alive[ped]==true end
e.DeleteEntity=function(ped)assert(ped~=10);alive[ped]=nil;deleted[#deleted+1]=ped end
e.SetModelAsNoLongerNeeded=function(model)released[#released+1]=model end
for _,name in ipairs({'SetEntityVisible','SetEntityCollision','FreezeEntityPosition','SetBlockingOfNonTemporaryEvents'})do
	e[name]=function(ped)assert(ped~=10,'The real player must never be changed by inspection')end
end
e.SetPlayerModel=function()error('Must never change the player model')end
e.json={encode=function(value)encoded=value;return 'encoded' end}
e.TriggerLatentServerEvent=function(...)latent[#latent+1]={...}end
local fail=false
e.Volia.Player.AppearanceInspection={snapshot=function(ped)assert(ped==10);return {complete=true}end,collect=function(ped,tattooType,checkpoint)
	assert(ped~=10 and (tattooType==3 or tattooType==4))
	for _=1,100 do checkpoint()end
	if fail then error('Fixture failure') end
	return {complete=true}
end}
local commands={}
e.RegisterCommand=function(name,callback,restricted)assert(not restricted);commands[name]=callback end
r.load('client/core/diagnostics/catalogs.lua')
r.load('client/features/player/catalog-export.lua')
assert(#created==0,'No automatic catalog work on startup')
assert(not commands.volia_catalog_export,'Catalog exports are exposed through the operator menu, not commands')
r.emit('volia:catalog:export',123,'spoof',1000,'all');r.advance(10);assert(#created==0,'Local and peer events cannot start an export')
r.emit('volia:catalog:export',65535,'ticket',1000,'all');r.advance(100)
assert(#created==2 and #deleted==2 and #released==2 and #latent==1)
assert(encoded.catalogs[1].data.models[1].name=='mp_m_freemode_01' and encoded.catalogs[1].data.models[2].name=='mp_f_freemode_01')
assert(encoded.complete and encoded.catalogs[1].id=='character' and encoded.catalogs[1].data.complete,'Catalog and current appearance completeness are reported explicitly')
assert(latent[1][3]=='ticket' and latent[1][4]=='encoded')
fail=true;r.emit('volia:catalog:export',65535,'failed',1000,'all');r.advance(100)
assert(#deleted==3 and #released==3 and #latent==1,'Failure releases the ped/model without uploading success')
assert(r.sent[#r.sent].event=='volia:catalog:export-failed')
fail=false;r.emit('volia:catalog:export',65535,'stopped',1000,'all');r.advance(0)
r.emit('onResourceStop',0,'volia');r.advance(100)
assert(#deleted==#created and #released==#created and #latent==1,'Resource stop cancels work and cleans the scratch ped')
-- Additional features participate without changes to the exporter or character collector.
local api=e.Volia.Diagnostics.Catalogs
assert(not pcall(api.register,'character',function()end),'Duplicate IDs are rejected')
assert(not pcall(api.register,'all',function()end),'The all scope is reserved')
local cleaned={}
local unregister=api.register('aaa_fixture',function(context)
 context.defer(function()cleaned[#cleaned+1]='aaa_fixture'end)
 return {complete=true,fixture=true}
end)
api.register('zzz_fixture',function(context)
 context.defer(function()cleaned[#cleaned+1]='zzz_fixture'end)
 return {complete=true,fixture=true}
end)
r.emit('volia:catalog:export',65535,'all-features',1000,'all');r.advance(100)
assert(#encoded.catalogs==3 and encoded.catalogs[1].id=='aaa_fixture' and encoded.catalogs[2].id=='character' and encoded.catalogs[3].id=='zzz_fixture','All contributors compose in deterministic order')
assert(cleaned[1]=='aaa_fixture' and cleaned[2]=='zzz_fixture','Contributor resources are released after collection')
local beforeScoped=#created
r.emit('volia:catalog:export',65535,'single',1000,'zzz_fixture');r.advance(100)
assert(#encoded.catalogs==1 and encoded.catalogs[1].id=='zzz_fixture' and #created==beforeScoped,'Selecting a scope runs only its collector')
unregister()
local uploads=#latent
r.emit('volia:catalog:export',65535,'removed',1000,'aaa_fixture');r.advance(100)
assert(#latent==uploads and r.sent[#r.sent].event=='volia:catalog:export-failed','Removed or unknown collectors report failure')
local faultCleanups=0
api.register('failure_fixture',function(context)
 context.defer(function()faultCleanups=faultCleanups+1 end)
 context.defer(function()error('cleanup failure')end)
 error('collection failure')
end)
r.emit('volia:catalog:export',65535,'failure',1000,'failure_fixture');r.advance(100)
assert(faultCleanups==1 and #latent==uploads,'One failing cleanup cannot prevent the other resource releases')
print('PASS: exhaustive character catalogs, cooperative lifecycle, extensible deterministic export registry, scopes and cleanup')
