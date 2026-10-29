local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local hashes,nextHash={},1000
e.GetHashKey=function(name)
 if not hashes[name]then nextHash=nextHash+1;hashes[name]=nextHash end
 return hashes[name]
end
hashes.WEAPON_FALL=4026531841
r.load('shared/player/damage-sources.lua');r.load('shared/player/injuries.lua');local I=e.Volia.Player.Injuries
local cases={
 fall={'WEAPON_FALL'},water={'WEAPON_DROWNING','WEAPON_DROWNING_IN_VEHICLE'},
 fire={'WEAPON_FIRE','WEAPON_MOLOTOV'},vehicle={'WEAPON_RUN_OVER_BY_CAR','WEAPON_RAMMED_BY_CAR','WEAPON_HELI_CRASH'},
 explosion={'WEAPON_EXPLOSION','WEAPON_GRENADE','WEAPON_STICKYBOMB','WEAPON_PIPEBOMB','WEAPON_PROXMINE','WEAPON_RPG','WEAPON_HOMINGLAUNCHER','WEAPON_GRENADELAUNCHER','WEAPON_COMPACTLAUNCHER'},
 electric={'WEAPON_ELECTRIC_FENCE','WEAPON_STUNGUN','WEAPON_STUNGUN_MP'},animal={'WEAPON_ANIMAL','WEAPON_COUGAR'},
 bleeding={'WEAPON_BARBED_WIRE','WEAPON_BLEEDING'},exhaustion={'WEAPON_EXHAUSTION'},water_cannon={'WEAPON_HIT_BY_WATER_CANNON'},
 melee={'WEAPON_UNARMED','WEAPON_KNIFE','WEAPON_NIGHTSTICK','WEAPON_HAMMER','WEAPON_BAT','WEAPON_GOLFCLUB','WEAPON_CROWBAR','WEAPON_BOTTLE','WEAPON_DAGGER','WEAPON_HATCHET','WEAPON_KNUCKLE','WEAPON_MACHETE','WEAPON_FLASHLIGHT','WEAPON_SWITCHBLADE','WEAPON_BATTLEAXE','WEAPON_POOLCUE','WEAPON_WRENCH','WEAPON_STONE_HATCHET'},
 weapon={'WEAPON_PISTOL','WEAPON_ASSAULTRIFLE','WEAPON_SNIPERRIFLE','WEAPON_PUMPSHOTGUN','WEAPON_FUTURE_DLC_FIREARM'},
}
for category,names in pairs(cases)do
 for _,name in ipairs(names)do assert(I.cause(e.GetHashKey(name))==category,name..' must classify as '..category)end
end
assert(I.cause(hashes.WEAPON_FALL-4294967296)=='fall','Signed and unsigned hashes classify identically')
assert(I.cause(0)=='unknown'and I.cause(nil)=='unknown')
print('PASS: all supported environmental causes, melee, explosives, firearms and signed native hashes')

assert(I.weaponLabel(e.GetHashKey('WEAPON_HEAVYSNIPER_MK2'))=='Великокаліберна снайперська гвинтівка Mk II')
assert(I.weaponLabel(e.GetHashKey('WEAPON_BATTLEAXE'))=='Бойова сокира')
assert(I.damageLabel({category='weapon',weaponHash=e.GetHashKey('WEAPON_PISTOL'),bone=31086})=='Ушкодження зброєю · Пістолет · Голова')
assert(I.bodyPart(9999)==nil and I.bodyPart(14201)=='Ліва стопа')
print('PASS: extended shared weapon names and validated body-part vocabulary')
