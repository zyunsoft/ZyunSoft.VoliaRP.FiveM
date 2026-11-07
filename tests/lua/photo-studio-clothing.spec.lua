local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local callbacks,screen={},nil
local ped,model=10,'mp_m_freemode_01'
local components,props={},{}
local enumCalls,releases=0,0
local preloadReady=true
local camera={focus='head',distance=1.25,angle=0,fov=35,height=0}
local active=false
local lastMetadata
local function noop()end
r.load('shared/player/character.lua');dofile('tests/lua/photo-studio-definitions-fixture.lua')(e)
e.PlayerId=function()return 0 end;e.PlayerPedId=function()return ped end
e.GetHashKey=function(v)return v end;e.GetEntityModel=function()return model end
e.RequestModel=noop;e.HasModelLoaded=function()return true end;e.SetModelAsNoLongerNeeded=noop
e.SetPlayerModel=function(_,m)model=m;ped=ped+1 end
e.HasPedHeadBlendFinished=function()return true end;e.SetPedHeadBlendData=noop;e.SetPedFaceFeature=noop;e.ClearPedDecorations=noop
e.GetGameBuildNumber=function()return 3788 end
e.Volia.Player.CharacterAppearance={beginExternalPreview=noop,endExternalPreview=noop,clearAppearancePreview=noop}
e.Volia.Player.Appearance={getStandardCatalogs=function()return {hair={{value='hair:1',label='Hair'}}}end}
e.SetPedComponentVariation=function(_,slot,drawable,texture)components[slot]={drawable,texture}end
e.ClearPedProp=function(_,slot)props[slot]=nil end
e.SetPedPropIndex=function(_,slot,drawable,texture)props[slot]={drawable,texture}end
e.GetPedDrawableVariation=function(_,slot)return components[slot][1]end
e.GetPedTextureVariation=function(_,slot)return components[slot][2]end
e.GetPedPropIndex=function(_,slot)return props[slot] and props[slot][1] or -1 end
e.GetPedPropTextureIndex=function(_,slot)return props[slot] and props[slot][2] or -1 end
e.GetNumberOfPedDrawableVariations=function(_,slot)assert(math.type(slot)=='integer','JSON slot indices must be integers at the native boundary');enumCalls=enumCalls+1;return 2 end
e.GetNumberOfPedPropDrawableVariations=e.GetNumberOfPedDrawableVariations
e.GetNumberOfPedTextureVariations=function(_,_,drawable)return drawable==0 and 2 or 3 end
e.GetNumberOfPedPropTextureVariations=e.GetNumberOfPedTextureVariations
e.GetPedCollectionNameFromDrawable=function(_,_,drawable)return drawable==0 and '' or 'customDlc' end
e.GetPedCollectionNameFromProp=e.GetPedCollectionNameFromDrawable
e.GetPedCollectionLocalIndexFromDrawable=function(_,_,drawable)return drawable end
e.GetPedCollectionLocalIndexFromProp=e.GetPedCollectionLocalIndexFromDrawable
e.GetHashNameForComponent=function()error('Photo selection must not query unused per-texture hashes')end;e.GetHashNameForProp=e.GetHashNameForComponent
e.IsPedComponentVariationValid=function(_,_,drawable,texture)return not(drawable==1 and texture==1)end
e.SetPedPreloadVariationData=function()return 0 end -- No meaningful component return value.
e.SetPedPreloadPropData=function()return 1 end
e.HasPedPreloadVariationDataFinished=function()return preloadReady and 1 or 0 end
e.HasPedPreloadPropDataFinished=e.HasPedPreloadVariationDataFinished
e.ReleasePedPreloadVariationData=function()releases=releases+1 end
e.ReleasePedPreloadPropData=e.ReleasePedPreloadVariationData
e.Volia.Presentation={isActive=function()return active end,cameraState=function()local copy={};for k,v in pairs(camera)do copy[k]=v end;return copy end,
 configureCamera=function(_,data)for k,v in pairs(data)do camera[k]=v end;return true end}
local scope={setVisible=function()return true end,suspendPresentation=function()active=false end,
 present=function(_,data)active=true;camera.focus=data.camera.initialFocus;camera.angle=0 end}
e.Volia.UI.registerScreen=function(_,value)screen=value end
e.Volia.UI.callback=function(key,fn)callbacks[key]=fn end
e.Volia.UI.requestServer=function(_,packet,done)lastMetadata=packet.data;done({ok=true,path='captures/test.webp'})end
e.GetResourceState=function()return 'started' end
e.exports={screencapture={requestScreenshot=function(_,_,fn)fn('source image')end}}
r.load('client/core/animations/poses.lua');r.load('client/features/player/clothing.lua');r.load('client/features/player/appearance-inspection.lua')
r.load('client/features/admin/photo-studio.lua');screen.onState({data={sessionId=7}},scope)
local function choose(data)
 local result;r.call(callbacks['photo-studio-subject'],data,function(value)result=value end);r.advance(30)
 assert(result and result.ok,result and result.error);return result
end
local first=choose({subject='top',gender=1})
assert(#first.options==4,'Invalid variants are excluded; each valid texture is a separate option')
local expected={'d00000_t00000','d00000_t00001','d00001_t00000','d00001_t00002'}
for i,code in ipairs(expected)do assert(first.options[i].value==code)end
local beforeReads=enumCalls
local last=choose({subject='top',gender=1,code=expected[4],includeOptions=false,preserveCamera=true})
assert(last.options==nil and last.code==expected[4] and enumCalls==beforeReads,'Selection reuses the catalog and does not resend all options')
assert(components[11][1]==1 and components[11][2]==2,'The exact model and final texture are applied')
local startedCapture
callbacks['photo-studio-capture']({batchScenarioId='top_male'},function(value)startedCapture=value end);r.advance(5)
callbacks['photo-studio-crop-result']({captureId=1,image='data:image/webp;base64,fixture'},noop)
assert(startedCapture.ok and lastMetadata.asset.collection=='customDlc' and lastMetadata.asset.localIndex==1)
assert(lastMetadata.asset.slot==11 and lastMetadata.asset.texture==2 and lastMetadata.build==3788,'Manifest metadata identifies the loaded asset and build')
local clothingCount=0
for _,definition in ipairs(e.Volia.Admin.PhotoStudio.definitions)do
 if definition.assetKind then
  clothingCount=clothingCount+1
  local result=choose({subject=definition.id,gender=1})
  assert(result.camera.focus==definition.focus,'Each category uses its camera framing')
  if definition.assetKind=='prop'then assert(props[definition.slot][1]==0 and #result.options==5)end
 end
end
assert(clothingCount==15,'Every gameplay clothing slot has a scenario')
choose({subject='trousers',gender=2})
assert(model=='mp_f_freemode_01' and components[4][1]==0,'Female scenarios use their own model and catalog')
preloadReady=false
local cancelled,previousRelease=nil,releases
r.call(callbacks['photo-studio-subject'],{subject='hat',gender=2},function(v)cancelled=v end)
r.advance(20);screen.onClose();r.advance(20)
assert(cancelled and not cancelled.ok and releases==previousRelease+1,'Closing during texture loading cancels the job and releases the preload')
print('PASS: all clothing scenarios, drawable/texture ordering, cached incremental selection, metadata, framing and preload cancellation')
