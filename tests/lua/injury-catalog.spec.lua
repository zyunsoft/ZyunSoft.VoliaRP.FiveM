local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local reference=dofile('tests/fixtures/damage-sources.lua')
local hashes={};for _,row in ipairs(reference.weapons)do hashes[row[1]]=row[2]end
-- Vehicle hashes use the same joaat algorithm as GET_HASH_KEY; compute in 32-bit
-- signed arithmetic so this also runs under the project's Fengari runtime.
local function joaat(name)
 local h=0
 local function add(a,b)local n=(a+b)%4294967296;return n>=2147483648 and n-4294967296 or n end
 local function unsigned(n)return n<0 and n+4294967296 or n end
 local function shr(n,b)return math.floor(unsigned(n)/2^b)end
 for c in name:lower():gmatch('.')do h=add(h,c:byte());h=add(h,h<<10);h=h~shr(h,6)end
 h=add(h,h<<3);h=h~shr(h,11);h=add(h,h<<15)
 return unsigned(h)
end
local calls=0
e.GetHashKey=function(name)calls=calls+1;return joaat(name)end
r.load('shared/player/damage-sources.lua');r.load('shared/player/injuries.lua');local I=e.Volia.Player.Injuries
local types={MELEE='melee',BULLET='weapon',EXPLOSIVE='explosion',ELECTRIC='electric',SMOKE='gas',FIRE='fire',
 FIRE_EXTINGUISHER='extinguisher',BARBED_WIRE='bleeding',WATER_CANNON='water_cannon',TRANQUILIZER='sedative',FALL='fall'}
local environmental={WEAPON_DROWNING='water',WEAPON_DROWNING_IN_VEHICLE='water',WEAPON_BLEEDING='bleeding',WEAPON_FALL='fall',
 WEAPON_EXHAUSTION='exhaustion',WEAPON_RAMMED_BY_CAR='vehicle',WEAPON_RUN_OVER_BY_CAR='vehicle',VEHICLE_WEAPON_ROTORS='vehicle',
 WEAPON_HELI_CRASH='vehicle',WEAPON_GRENADELAUNCHER_SMOKE='gas'}
local animals={WEAPON_ANIMAL=true,WEAPON_COUGAR=true,WEAPON_ANIMAL_RETRIEVER=true,WEAPON_SMALL_DOG=true,WEAPON_TIGER_SHARK=true,
 WEAPON_HAMMERHEAD_SHARK=true,WEAPON_KILLER_WHALE=true,WEAPON_BOAR=true,WEAPON_PIG=true,WEAPON_COYOTE=true,WEAPON_DEER=true,
 WEAPON_HEN=true,WEAPON_RABBIT=true,WEAPON_CAT=true,WEAPON_COW=true}
for _,name in ipairs(reference.cfxWeapons)do
 assert(e.Volia.Player.DamageSources[name],'Official Cfx source missing: '..name)
end
local seen={}
for _,row in ipairs(reference.weapons)do
 local name,hash,kind=table.unpack(row)
 assert(joaat(name)==hash,'Reference hash mismatch: '..name)
 assert(not seen[hash],'Hash collision: '..name);seen[hash]=name
 local expected=environmental[name]or(animals[name]and'animal')or types[kind]or'impact'
 assert(I.cause(hash)==expected,name..': expected '..expected..', got '..I.cause(hash))
 assert(I.cause(hash-4294967296)==expected,'Signed hash: '..name)
 local label=I.weaponLabel(hash)
 assert(label and not label:find('#',1,true)and label:find('[\194-\244]'),'Ukrainian label missing: '..name)
end
for _,name in ipairs(reference.vehicleWeapons)do
 local hash=joaat(name);local category=I.cause(hash)
 assert(e.Volia.Player.DamageSources[name],'Vehicle source missing: '..name)
 assert(category~='unknown','Vehicle category missing: '..name)
 assert(not I.weaponLabel(hash):find('#',1,true),'Vehicle label missing: '..name)
end
local catalogHashes={}
for name,definition in pairs(e.Volia.Player.DamageSources)do
 local hash=joaat(name)
 assert(not catalogHashes[hash],'Catalog hash collision: '..name)
 catalogHashes[hash]=name
 assert(I.Causes[definition[1]],'Unregistered cause: '..name)
end
assert(I.damageLabel({category='fall',weaponHash=hashes.WEAPON_FALL})=='Падіння','Do not repeat an environmental label')
assert(I.damageLabel({category='vehicle',weaponHash=hashes.WEAPON_RUN_OVER_BY_CAR,sourceLabel='Автомобіль'})=='ДТП · Наїзд транспорту · Автомобіль')
local initialCalls=calls;I.cause(hashes.WEAPON_PISTOL);I.weaponLabel(hashes.WEAPON_PISTOL)
assert(calls==initialCalls,'Catalog must be hashed once, shared by all consumers')
local hits={}
e.HasEntityBeenDamagedByWeapon=function(_,hash)return hits[hash]==true end
hits[hashes.WEAPON_TRANQUILIZER]=true
assert(I.observedWeapon(101)==hashes.WEAPON_TRANQUILIZER,'Native ledger includes newly covered sources')
hits[hashes.WEAPON_STUNROD]=true
assert(I.observedWeapon(101)==nil,'Multiple sources must not be guessed')
assert(calls==initialCalls,'Ledger must reuse the catalog hash cache')
assert(I.cause(nil)=='unknown'and I.cause(0)=='unknown'and I.cause(0.5)=='unknown')
print(('PASS: %d extracted standard weapons and %d vehicle loadouts; real signed/unsigned hashes, types, labels, cached native ledger and ambiguity'):format(#reference.weapons,#reference.vehicleWeapons))
