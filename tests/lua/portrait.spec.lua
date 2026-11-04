local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local mt
local function v(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
mt={__add=function(a,b)return v(a.x+b.x,a.y+b.y,a.z+b.z)end,
 __sub=function(a,b)return v(a.x-b.x,a.y-b.y,a.z-b.z)end,
 __mul=function(a,b)if type(a)=='number'then a,b=b,a end;return v(a.x*b,a.y*b,a.z*b)end,
 __div=function(a,b)return v(a.x/b,a.y/b,a.z/b)end,
 __len=function(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end}
e.vector3=v
local entities,sourcePed = {[1]=v(100,200,30)},1
local camera,angles,fov=v(90,195,31),v(0,0,0),50
local nearDof,farDof=0.8,100.0
local animLoaded,playing=true,false
local poseStarts,poseFrame,poseRate,removedDict,visibility=0,nil,nil,0,{}
local matrix,deleted,cloneFlags
local function noop()end
e.PlayerPedId=function()return sourcePed end
e.DoesEntityExist=function(entity)return entities[entity]~=nil end
e.GetEntityModel=function()return 100 end
e.GetModelDimensions=function()return v(-.3,-.2,-1),v(.3,.2,1)end
e.GetFinalRenderedCamCoord=function()return camera end
e.GetFinalRenderedCamRot=function(order)assert(order==2);return angles end
e.GetFinalRenderedCamFov=function()return fov end
e.GetFinalRenderedCamNearDof=function()return nearDof end
e.GetFinalRenderedCamFarDof=function()return farDof end
e.ClonePed=function(ped,network,host,sharedHead)cloneFlags={ped,network,host,sharedHead};entities[2]=v(100,200,30);return 2 end
e.DeleteEntity=function(entity)assert(entity==2);deleted=entity;entities[entity]=nil end
e.SetEntityMatrix=function(entity,fx,fy,fz,rx,ry,rz,ux,uy,uz,x,y,z)
 assert(entity==2);matrix={forward=v(fx,fy,fz),right=v(rx,ry,rz),up=v(ux,uy,uz),position=v(x,y,z)};entities[entity]=matrix.position
end
for _,name in ipairs({'CreateCam','DestroyCam','RenderScriptCams','SetCamCoord','SetGameplayCamRelativeHeading','SetGameplayCamRelativePitch','SetEntityLocallyInvisible','SetFrontendActive'})do
 e[name]=function()error('Portrait must not mutate the camera, frontend or original player: '..name)end
end
for _,name in ipairs({'SetEntityAsMissionEntity','SetEntityCollision','SetEntityInvincible','SetBlockingOfNonTemporaryEvents','ClearPedTasksImmediately','FreezeEntityPosition','SetEntityAlwaysPrerender'})do e[name]=function(entity)assert(entity==2)end end
e.SetEntityVisible=function(entity,value)assert(entity==2,'Original visibility is unchanged');visibility[entity]=value end
for _,name in ipairs({'SetPedCanRagdoll','SetPedCanHeadIk','SetPedCanArmIk','SetPedCanTorsoIk','SetPedCanTorsoReactIk','SetPedCanUseAutoConversationLookat','SetPedCanPlayAmbientAnims','SetPedCanPlayAmbientBaseAnims','SetPedCanPlayAmbientIdles'})do
 e[name]=function(entity)assert(entity==2,'Pose changes target the clone only')end
end
e.RequestAnimDict=noop
e.HasAnimDictLoaded=function()return animLoaded end
e.RemoveAnimDict=function()removedDict=removedDict+1 end
e.GetAnimDuration=function()return 1 end
e.TaskPlayAnim=function(entity,dictionary,name,blendIn,blendOut,duration,flags)
 assert(entity==2 and dictionary=='amb@world_human_stand_impatient@male@no_sign@base' and name=='base' and flags==9)
 poseStarts=poseStarts+1;playing=true
end
e.TaskPlayAnimAdvanced=e.TaskPlayAnim
e.IsEntityPlayingAnim=function(entity)assert(entity==2);return playing end
e.SetEntityAnimCurrentTime=function(entity,_,_,phase)assert(entity==2);poseFrame=phase end
e.SetEntityAnimSpeed=function(entity,_,_,speed)assert(entity==2);poseRate=speed end
e.StopAnimTask=function(entity)assert(entity==2);playing=false end
e.IsPedRagdoll=function()return false end
e.IsPedFalling=function()return false end
e.DrawLightWithRange=noop
e.Volia.Presentation={}
r.load('client/core/animations/service.lua')
r.load('client/core/animations/poses.lua')
r.load('client/core/presentation/portrait.lua')
local portrait=e.Volia.Presentation.Portrait
local bounds={x=.1,y=.2,width=.2,height=.65,aspect=16/9}
assert(portrait.start('inventory',1,bounds))
assert(cloneFlags[1]==1 and cloneFlags[2]==false and cloneFlags[3]==false and cloneFlags[4]==false)
assert(entities[1].x==100 and entities[1].y==200 and entities[1].z==30)
r.advance(1)
assert(poseStarts==1 and poseFrame==0 and poseRate==0 and visibility[2], 'The visible clone holds the same neutral frame as creation')
local function dot(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end
local function checkProjection(rect)
 local yaw,pitch,roll=math.rad(angles.z),math.rad(angles.x),math.rad(angles.y)
 local forward=v(-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch))
 local horizontal=v(math.cos(yaw),math.sin(yaw),0)
 local vertical=v(math.sin(yaw)*math.sin(pitch),-math.cos(yaw)*math.sin(pitch),math.cos(pitch))
 local right=horizontal*math.cos(roll)+vertical*math.sin(roll)
 local up=vertical*math.cos(roll)-horizontal*math.sin(roll)
 local delta=matrix.position-camera;local distance=dot(delta,forward)
 local x=.5+dot(delta,right)/(2*distance*math.tan(math.rad(fov/2))*rect.aspect)
 local y=.5-dot(delta,up)/(2*distance*math.tan(math.rad(fov/2)))
 assert(math.abs(x-rect.x-rect.width/2)<.00001 and math.abs(y-rect.y-rect.height/2)<.00001,'Model stays centred in NUI')
 assert(math.abs(#matrix.forward-#matrix.right)<.00001 and math.abs(#matrix.up-#matrix.right)<.00001,'Uniform scale preserves appearance proportions')
 assert(math.abs(dot(matrix.forward,matrix.right))<.00001,'Rotation basis stays orthogonal')
 return distance
end
assert(checkProjection(bounds)>=2.5,'Default portrait stays away from the blurred foreground')
local originalCamera,originalAngles=camera,angles
local previous=matrix.forward
assert(portrait.rotate('inventory',80));r.advance(1)
assert(#(matrix.forward-previous)>.01);assert(camera==originalCamera and angles==originalAngles)
checkProjection(bounds)
assert(poseStarts==1 and poseFrame==0 and poseRate==0,'Rotation does not restart or advance the held pose')
nearDof,farDof=6,12;r.advance(1)
local focusDepth=checkProjection(bounds)
assert(focusDepth>nearDof and focusDepth<farDof,'Framing follows the focus interval without changing camera settings')
nearDof,farDof=0/0,0;r.advance(1)
assert(math.abs(checkProjection(bounds)-3)<.00001,'Invalid or disabled DoF uses the normal presentation distance')
nearDof,farDof=0.8,100
camera,angles,fov=v(70,50,90),v(-25,12,145),75
r.advance(1);checkProjection(bounds)
bounds={x=.25,y=.1,width=.3,height=.75,aspect=21/9}
assert(portrait.frame('inventory',bounds));r.advance(1);checkProjection(bounds)
assert(not portrait.frame('inventory',{x=-1,y=0,width=.1,height=.5,aspect=1}))
assert(not portrait.rotate('inventory',0/0))
assert(not portrait.start('another',1,bounds))
assert(portrait.stop('inventory') and deleted==2 and not entities[2]);assert(not portrait.stop('inventory'))
assert(removedDict==1,'Closing releases the animation dictionary')
animLoaded=false
assert(portrait.start('inventory',1,bounds));assert(not visibility[2],'No unfrozen pose flashes before the dictionary loads')
portrait.stop('inventory');animLoaded=true;r.advance(1)
assert(not entities[2] and not visibility[2],'Late loading never revives a closed portrait')
assert(portrait.start('inventory',1,bounds));r.emit('volia:player:character:loading',nil);assert(not portrait.isActive('inventory') and not entities[2])
assert(portrait.start('inventory',1,bounds));sourcePed=3;r.advance(1);assert(not entities[2]);sourcePed=1
assert(not portrait.start('inventory',1,{x=-1,y=0,width=.1,height=.5,aspect=1}))
assert(not entities[2])
e.SetEntityMatrix=function()error('native failure')end
assert(not portrait.start('inventory',1,bounds));assert(not entities[2],'Failed startup releases the clone')
print('PASS: local clone, held shared pose, focus distance, fixed gameplay camera, rotation, projection and cancelled animation cleanup')
