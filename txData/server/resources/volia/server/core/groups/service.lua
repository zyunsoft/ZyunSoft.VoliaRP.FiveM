local G=Volia.Groups
local groups=G.Repository.load()
local membership,preferences,types={},{},{personal={}}
local listeners={}
function G.onChanged(listener)
 assert(type(listener)=='function')
 listeners[listener]=true
 return function()listeners[listener]=nil end
end
local function notify(affected)
 for listener in pairs(listeners)do
  local ok,err=pcall(listener,affected)
  if not ok then Volia.Logger.error('Group change listener failed: '..tostring(err))end
 end
end
local function changed(group,extra)
 local affected={};for id in pairs(group.members)do affected[id]=true end
 if extra then affected[extra]=true end
 notify(affected)
end
local function count(items)local n=0;for _ in pairs(items)do n=n+1 end;return n end
local function index(group)
 for id in pairs(group.members)do membership[id]=membership[id] or {};membership[id][group.id]=true end
end
for _,group in pairs(groups)do index(group)end
function G.registerType(kind)
 assert(type(kind)=='string' and kind:match('^[%w_-]+$') and not types[kind],'Duplicate group type')
 types[kind]={}
end
function G.get(id)return groups[id]end
function G.forCharacter(id)return membership[tostring(id)] or {}end
function G.preferences(id)
 id=tostring(id)
 if not preferences[id]then preferences[id]=G.Repository.preferences(id)end
 return preferences[id]
end
function G.create(id,kind,owner,name)
 owner=tostring(owner)
 if type(id)~='string' or id=='' or type(name)~='string' or not types[kind] or groups[id]
  or (kind=='personal' and id~='personal:'..owner)
  or count(G.forCharacter(owner))+((kind=='personal' or groups['personal:'..owner]) and 1 or 2)>G.Config.maxGroups then return end
 local group={id=id,kind=kind,owner=owner,name=name,members={[owner]={name=name}}}
 groups[id]=group;index(group);G.Repository.save(group,true,groups);changed(group)
 return group
end
function G.ensure(character)
 local id=tostring(character.id)
 local name=(character.firstName or '')..' '..(character.lastName or '')
 local group=groups['personal:'..id] or G.create('personal:'..id,'personal',id,name)
 for groupId in pairs(G.forCharacter(id))do
  local value=groups[groupId]
  if value.members[id].name~=name or (value.owner==id and value.name~=name and value.kind=='personal')then
   value.members[id].name=name
   if value.owner==id and value.kind=='personal'then value.name=name end
   G.Repository.save(value,false,groups);changed(value)
  end
 end
 return group
end
function G.canJoin(id,characterId)
 local group=groups[id];characterId=tostring(characterId)
 return group and not group.members[characterId] and count(group.members)<G.Config.maxMembers
  and count(G.forCharacter(characterId))+(groups['personal:'..characterId] and 1 or 2)<=G.Config.maxGroups
end
function G.join(id,character)
 local key=tostring(character.id);if not G.canJoin(id,key)then return false end
 local group=groups[id]
 group.members[key]={name=(character.firstName or '')..' '..(character.lastName or '')}
 membership[key]=membership[key] or {};membership[key][id]=true
 G.Repository.save(group,false,groups);changed(group);return true
end
function G.remove(id,characterId)
 local group=groups[id];characterId=tostring(characterId)
 if not group or group.owner==characterId or not group.members[characterId]then return false end
 group.members[characterId]=nil;membership[characterId][id]=nil
 local pref=G.preferences(characterId)
 local order={};for _,groupId in ipairs(pref.order)do if groupId~=id then order[#order+1]=groupId end end
 pref.order=order;pref.colors[id]=nil;G.Repository.savePreferences(characterId,pref)
 G.Repository.save(group,false,groups);changed(group,characterId);return true
end
function G.savePreferences(characterId,value)
 local key=tostring(characterId)
 if type(value)~='table' or type(value.order)~='table' or type(value.colors)~='table' or #value.order>G.Config.maxGroups then return false end
 local next={order={},colors={}};local seen={};local n=0
 for i,id in pairs(value.order)do
  n=n+1
  if type(i)~='number' or i%1~=0 or i<1 or i>#value.order or type(id)~='string' or not G.forCharacter(key)[id] or seen[id]then return false end
  seen[id]=true
 end
 if n~=#value.order then return false end
 for _,id in ipairs(value.order)do next.order[#next.order+1]=id end
 for id,color in pairs(value.colors)do
  if not G.forCharacter(key)[id] or not G.color(color)then return false end
  next.colors[id]=color:lower()
 end
 for id in pairs(G.forCharacter(key))do if not seen[id]then next.order[#next.order+1]=id end end
 G.Repository.savePreferences(key,next);preferences[key]=next
 notify({[key]=true})
 return true
end
function G.common(a,b)
 local ids={};for id in pairs(G.forCharacter(a))do if G.forCharacter(b)[id]then ids[#ids+1]=id end end
 return ids
end
function G.snapshot(characterId,online)
 local key=tostring(characterId);local pref=G.preferences(key);local result={characterId=key,groups={}}
 local rank={};for i,id in ipairs(pref.order)do rank[id]=i end
 for id in pairs(G.forCharacter(key))do
  local group=groups[id];local members={}
  for memberId,member in pairs(group.members)do
   local active=online and online[memberId]
   members[#members+1]={id=memberId,name=member.name,publicId=active and active.player or nil,owner=memberId==group.owner,online=active~=nil}
  end
  table.sort(members,function(a,b)if a.owner~=b.owner then return a.owner end;return a.name<b.name end)
  result.groups[#result.groups+1]={id=id,kind=group.kind,name=group.kind=='personal' and ('Група: '..group.name) or group.name,
   own=group.owner==key,canManage=group.kind=='personal' and group.owner==key,color=pref.colors[id] or G.Config.defaultColor,members=members}
 end
 table.sort(result.groups,function(a,b)local x,y=rank[a.id] or 999,rank[b.id] or 999;if x~=y then return x<y end;return a.id<b.id end)
 return result
end
-- Features (trackers, concealment, faction rules) decide each channel on the server.
local visibility={}
function G.registerVisibilityPolicy(id,policy)
 assert(type(id)=='string' and not visibility[id] and type(policy)=='function')
 visibility[id]=policy
 return function()if visibility[id]==policy then visibility[id]=nil end end
end
function G.visible(viewer,target,channel)
 for _,policy in pairs(visibility)do
  local ok,allowed=pcall(policy,viewer,target,channel)
  if not ok or allowed~=true then return false end
 end
 return true
end
