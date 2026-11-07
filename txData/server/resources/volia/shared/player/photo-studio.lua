Volia.Admin = Volia.Admin or {}
local Studio = {definitions=json.decode(LoadResourceFile(GetCurrentResourceName(), 'shared/player/photo-studio-scenarios.json')), byId={}}
Volia.Admin.PhotoStudio = Studio
for _, definition in ipairs(Studio.definitions) do
 assert(not Studio.byId[definition.id], 'Duplicate photo scenario')
 if definition.assetKind then
  assert(type(definition.slot)=='number' and definition.slot%1==0, 'Invalid clothing slot')
  -- JSON decoders may produce floats; native component/prop arguments require integers.
  definition.slot=math.floor(definition.slot)
 end
 Studio.byId[definition.id] = definition
end
function Studio.supports(subject, gender)
 local definition = Studio.byId[subject]
 if not definition then return false end
 for _, value in ipairs(definition.genderOptions) do if value == gender then return true end end
 return false
end
function Studio.variantCode(drawable, texture)
 return ('d%05d_t%05d'):format(drawable, texture)
end
function Studio.parseVariant(subject, code)
 local definition = Studio.byId[subject]
 if not definition or not definition.assetKind or type(code) ~= 'string' then return end
 local drawable, texture = code:match('^d(%d+)_t(%d+)$')
 drawable, texture = tonumber(drawable), tonumber(texture)
 if not drawable or not texture or drawable > 99999 or texture > 99999
  or code ~= Studio.variantCode(drawable, texture) then return end
 return {kind=definition.assetKind, slot=definition.slot, drawable=drawable, texture=texture}
end
