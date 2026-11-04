local Offroad={}
Volia.Vehicle.Offroad=Offroad
-- Initial gameplay balance: fraction of the tuned maximum and an absolute km/h ceiling.
-- Profiles describe capability, not tyre appearance or the closest road node.
Offroad.profiles={
 road={track={0.65,80},rough={0.45,55},sand={0.30,35},mud={0.20,20},rock={0.25,25}},
 suv={track={0.85,115},rough={0.75,90},sand={0.60,65},mud={0.45,45},rock={0.50,55}},
 offroad={track={0.95,140},rough={0.90,110},sand={0.80,90},mud={0.70,65},rock={0.75,75}},
}
Offroad.classProfiles={[2]='suv',[9]='offroad'}
-- Explicit per-model capability overrides; add-on vehicles can use the same configuration.
Offroad.modelProfiles={sanchez='offroad',sanchez2='offroad',enduro='offroad',manchez='offroad',manchez2='offroad',manchez3='offroad',bf400='offroad'}
-- GET_VEHICLE_WHEEL_SURFACE_MATERIAL returns materials.dat indices, NOT material hashes.
-- Unlisted surfaces (including asphalt, concrete, paving, metal bridges) impose no offroad cap.
Offroad.materials={
 [9]='rock', -- ROCK
 [10]='rock', -- ROCK_MOSSY
 [16]='rock', -- SANDSTONE_SOLID
 [17]='rock', -- SANDSTONE_BRITTLE
 [18]='sand', -- SAND_LOOSE
 [19]='track', -- SAND_COMPACT
 [20]='sand', -- SAND_WET
 [21]='track', -- SAND_TRACK
 [22]='sand', -- SAND_UNDERWATER
 [23]='sand', -- SAND_DRY_DEEP
 [24]='sand', -- SAND_WET_DEEP
 [27]='rough', -- SNOW_LOOSE
 [28]='track', -- SNOW_COMPACT
 [29]='mud', -- SNOW_DEEP
 [31]='rough', -- GRAVEL_SMALL
 [32]='rough', -- GRAVEL_LARGE
 [33]='sand', -- GRAVEL_DEEP
 [34]='rough', -- GRAVEL_TRAIN_TRACK
 [35]='track', -- DIRT_TRACK
 [36]='track', -- MUD_HARD
 [37]='rough', -- MUD_POTHOLE
 [38]='mud', -- MUD_SOFT
 [39]='mud', -- MUD_UNDERWATER
 [40]='mud', -- MUD_DEEP
 [41]='mud', -- MARSH
 [42]='mud', -- MARSH_DEEP
 [43]='rough', -- SOIL
 [44]='track', -- CLAY_HARD
 [45]='mud', -- CLAY_SOFT
 [46]='rough', -- GRASS_LONG
 [47]='rough', -- GRASS
 [48]='rough', -- GRASS_SHORT
 [49]='rough', -- HAY
 [50]='rough', -- BUSHES
 [51]='rough', -- TWIGS
 [52]='rough', -- LEAVES
 [53]='rough', -- WOODCHIPS
}
function Offroad.surfaceLimit(baseSpeed,profile,material)
 local group=Offroad.materials[material]
 if not group then return nil end
 local rule=assert(Offroad.profiles[profile],'Unknown offroad capability profile')[group]
 return math.min(baseSpeed,baseSpeed*rule[1],rule[2]/3.6)
end
-- Only wheels in contact contribute; mixed road/terrain contact blends their individual caps.
function Offroad.speedLimit(baseSpeed,profile,surfaces)
 if type(baseSpeed)~='number' or baseSpeed~=baseSpeed or baseSpeed<=0 or baseSpeed==math.huge then return nil end
 local sum,count,restricted,rail=0,0,false,nil
 for _,material in ipairs(surfaces) do
  local limit=Offroad.surfaceLimit(baseSpeed,profile,material)
  if material==34 then rail=limit end
  sum=sum+(limit or baseSpeed);count=count+1
  restricted=restricted or limit~=nil
 end
 if not restricted or count==0 then return nil end
 -- A wheel on railway ballast is an obstacle to the whole axle. Metal rail
 -- contact on the other wheels must not dilute it towards road speed.
 return rail or sum/count
end
