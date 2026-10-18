local callbacks, screen, preview, expectedModel = {}, nil, nil, nil
local function noop() end
local env = setmetatable({
  Volia = {
    Player = {
      CharacterModels = {byGender={[1]='mp_m_freemode_01',[2]='mp_f_freemode_01'}},
      StarterOutfits = {
        {code='male.1',gender=1,items={topCode='male-top'}},
        {code='female.1',gender=2,items={topCode='female-top'}},
      },
      Character = {
        isSpawning=function() return true end,
        setOutfitPreview=function(outfit, model) preview=outfit; expectedModel=model end,
      },
    },
    World={Time={setPresentationOverride=noop},Weather={setPresentationOverride=noop}},
    UI={registerScreen=function(_, definition) screen=definition end},
  },
  RegisterNUICallback=function(name, handler) callbacks[name]=handler end,
  RegisterNetEvent=noop, AddEventHandler=noop, RequestAnimDict=noop, CreateThread=noop,
  GetEntityModel=function() error('Preview selection must not depend on the currently loading ped') end,
}, {__index=_G})
assert(loadfile('txData/server/resources/volia/client/features/player/character-creation.lua','t',env))()
screen.onState({id='character-creation',data={character={gender=2}}})
local result
callbacks['character-creation-outfit-preview']({visible=true,code='female.1'},function(value) result=value end)
assert(result.ok and preview.topCode=='female-top' and expectedModel=='mp_f_freemode_01',
  'A preview selected while a model is loading must be retained for the expected gender')
callbacks['character-creation-outfit-preview']({visible=true,code='male.1'},function(value) result=value end)
assert(not result.ok and preview.topCode=='female-top', 'Wrong-gender requests must not replace the desired outfit')
callbacks['character-creation-outfit-preview']({visible=false},function(value) result=value end)
assert(result.ok and next(preview)==nil, 'Face tabs must switch back to underwear')
print('PASS: outfit preview during model loading, gender validation, hidden clothing')
