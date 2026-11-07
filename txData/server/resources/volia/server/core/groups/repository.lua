-- Durable adapter. Group membership is character-owned, never account settings.
-- A service repository can replace this boundary without changing gameplay/UI.
local R={};Volia.Groups.Repository=R
local S=Volia.Persistence.Snapshots
function R.load()
 local index=S.read('groups','index') or {ids={}}
 local result={}
 for _,id in ipairs(index.ids)do local value=S.read('groups',id);if value then result[id]=value end end
 return result
end
function R.save(group,isNew,all)
 S.write('groups',group.id,group)
 if isNew then
  local ids={};for id in pairs(all)do ids[#ids+1]=id end;table.sort(ids)
  S.write('groups','index',{ids=ids})
 end
end
function R.preferences(id)return S.read('group-preferences',id) or {order={},colors={}}end
function R.savePreferences(id,value)S.write('group-preferences',id,value)end
