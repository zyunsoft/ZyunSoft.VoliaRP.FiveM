-- Local durable snapshots are independent of the acknowledged service outbox.
-- Callers own their schema and lifecycle; each key is replaced atomically by KVP.
Volia.Persistence=Volia.Persistence or{}
local Snapshots={};Volia.Persistence.Snapshots=Snapshots
local function key(owner,id)
 assert(type(owner)=='string'and owner:match('^[%w_.-]+$')and type(id)=='string'and #id>0)
 return 'snapshot:'..owner..':'..id
end
function Snapshots.read(owner,id)
 local raw=GetResourceKvpString(key(owner,id))
 if not raw then return end
 local ok,value=pcall(json.decode,raw)
 if not ok or type(value)~='table'then error('Invalid local snapshot: '..owner..':'..id)end
 return value
end
function Snapshots.write(owner,id,value)
 assert(type(value)=='table')
 SetResourceKvp(key(owner,id),json.encode(value))
end
function Snapshots.delete(owner,id)DeleteResourceKvp(key(owner,id))end
