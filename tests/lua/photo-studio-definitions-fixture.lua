return function(env)
 local oldJson, oldLoader, oldName = env.json, env.LoadResourceFile, env.GetCurrentResourceName
 local data = assert(loadfile(assert(os.getenv('VOLIA_TEST_PHOTO_SCENARIOS')), 't', env))()
 for _, definition in ipairs(data) do if definition.slot then definition.slot=definition.slot+0.0 end end
 env.json={decode=function()return data end};env.LoadResourceFile=function()return 'fixture' end
 env.GetCurrentResourceName=function()return 'volia' end
 assert(loadfile('txData/server/resources/volia/shared/player/photo-studio.lua', 't', env))()
 env.json, env.LoadResourceFile, env.GetCurrentResourceName=oldJson, oldLoader, oldName
end
