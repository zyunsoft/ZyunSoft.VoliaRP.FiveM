-- Existing feature tests use the actual core API with an in-memory native bag.
return function(r,realm)
 local e=r.env
 if e.Volia.Vehicle.State then return end
 local bags={}
 e.Entity=e.Entity or function(entity)
  bags[entity]=bags[entity] or {set=function(self,key,value)self[key]=value end}
  return {state=bags[entity]}
 end
 e.GetEntityType=e.GetEntityType or function()return 2 end
 r.load('shared/vehicle/state.lua')
 if realm=='server' then r.load('shared/vehicle/synchronization.lua');r.load('server/core/vehicle/state.lua')
 else r.load('client/core/vehicle/native-state.lua');e.Volia.Vehicle.State.isReady=function()return true end end
end
