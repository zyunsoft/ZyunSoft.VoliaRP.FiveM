local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local ped=1;local flags={[1]=true,[2]=true};local invincible=false
 e.PlayerId=function()return 0 end;e.PlayerPedId=function()return ped end
 e.DoesEntityExist=function()return true end
 e.CanPedRagdoll=function(entity)return flags[entity]end
 e.SetPedCanRagdoll=function(entity,value)flags[entity]=value end
 e.GetPlayerInvincible=function()return invincible end
 e.SetPlayerInvincible=function(_,value)invincible=value end
r.load('client/core/player/protection.lua');local P=e.Volia.Player.Protection
assert(not P.isRagdollSuppressed())
local release=P.acquire('zone',{noRagdoll=true});assert(flags[1]==false)
assert(P.isRagdollSuppressed(),'Crash handling can query an active noRagdoll lease without trusting seated native state')
ped=2
P.setCanRagdoll(2,true)
assert(flags[1]==true and flags[2]==false,'A new ped never bypasses an active noRagdoll owner before frame refresh')
release();assert(flags[2]==true and not invincible,'Lease release restores the requested gameplay ragdoll state')
assert(not P.isRagdollSuppressed())
print('PASS: ped replacement preserves ragdoll lease priority and requested restoration')
