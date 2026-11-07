-- Domain limits and display rules shared by all group types.
Volia.Groups={Config={radius=500,pingRange=300,pingLifetimeMs=5000,updateMs=500,pingCooldownMs=1000,inviteCooldownMs=3000,maxGroups=16,maxMembers=64,defaultColor='#55e6b1'}}
local G=Volia.Groups
function G.color(value)return type(value)=='string' and value:match('^#%x%x%x%x%x%x$')~=nil end
function G.distanceSquared(a,b)return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2 end
function G.preferred(ids,preferences)
 local available={};for _,id in ipairs(ids)do available[id]=true end
 for _,id in ipairs(preferences.order or {})do if available[id]then return id,(preferences.colors or {})[id] or G.Config.defaultColor end end
 table.sort(ids)
 return ids[1],(preferences.colors or {})[ids[1]] or G.Config.defaultColor
end

-- Group transport owns its schema; it does not depend on vehicle state DTOs.
function G.point(value)
 if type(value)~='table' then return false end
 for key,n in pairs(value)do
  if (key~='x' and key~='y' and key~='z') or type(n)~='number' or n~=n or math.abs(n)>100000 then return false end
 end
 return value.x~=nil and value.y~=nil and value.z~=nil
end
function G.sameMarkers(a,b)
 if not a or #a~=#b then return false end
 local function same(first,second)
  for key,value in pairs(first)do
   if key=='point' then
    if not second.point or value.x~=second.point.x or value.y~=second.point.y or value.z~=second.point.z then return false end
   elseif key~='remainingMs' and value~=second[key]then return false end
  end
  return true
 end
 for i,item in ipairs(a)do if not same(item,b[i]) or not same(b[i],item)then return false end end
 return true
end
