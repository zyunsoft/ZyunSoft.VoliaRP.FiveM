-- Game-native boundary for exercising the real shared animation scope in repair tests.
return function(r,s)
 local e=r.env
 e.IsPedHuman=function()return true end
 e.IsPedRagdoll=function()return s.ragdoll or false end
 e.IsPedFalling=function()return false end;e.IsEntityInAir=function()return false end
 e.IsPedOnFoot=function()return true end;e.IsPedJumping=function()return false end
 e.IsPedClimbing=function()return false end;e.IsEntityInWater=function()return false end
 e.IsPedSwimming=function()return false end;e.IsPedSwimmingUnderWater=function()return false end
 e.IsPedInMeleeCombat=function()return false end;e.IsPedGettingIntoAVehicle=function()return false end
 e.IsPlayerSwitchInProgress=function()return false end
 e.RequestAnimDict=function(name)assert(name=='mini@repair');s.animationRequested=true end
 e.HasAnimDictLoaded=function()return not s.loadingAnimation end
 e.RemoveAnimDict=function()s.animationReleased=(s.animationReleased or 0)+1 end
 e.GetAnimDuration=function()return s.missingClip and 0 or 2.0 end
 e.TaskPlayAnim=function(_,dictionary,clip,_,_,duration,flags)
  assert(dictionary=='mini@repair' and clip=='fixing_a_ped' and duration==-1 and flags==1)
  if s.animationError then error('Native animation failed')end
  s.playing=true;s.animationPlayed=(s.animationPlayed or 0)+1
 end
 e.StopAnimTask=function()s.playing=false;s.animationStopped=(s.animationStopped or 0)+1 end
 e.IsEntityPlayingAnim=function()return s.playing end
 e.SetEntityAnimSpeed=function()end
 e.GetHeadingFromVector_2d=function(x,y)assert(type(x)=='number' and type(y)=='number');return 90 end
 e.SetEntityHeading=function(_,heading)s.facing=heading end
 r.load('client/core/animations/service.lua')
end
