-- KVP fake with a durable boundary: tests can restart from the last flush.
local function clone(v)if type(v)~='table'then return v end;local c={};for k,x in pairs(v)do c[k]=clone(x)end;return c end
return function(e,seed)
 local values,durable={},{}
 local state={writes=0,deletes=0,flushes=0,reads=0}
 for key,value in pairs(seed or{})do values[key]=e.json.encode(value)end
 local function commit()durable=clone(values)end
 commit()
 e.GetResourceKvpString=function(key)state.reads=state.reads+1;return values[key]end
 e.SetResourceKvpNoSync=function(key,value)state.writes=state.writes+1;values[key]=value end
 e.DeleteResourceKvpNoSync=function(key)state.deletes=state.deletes+1;values[key]=nil end
 e.FlushResourceKvp=function()state.flushes=state.flushes+1;commit()end
 e.SetResourceKvp=function(key,value)e.SetResourceKvpNoSync(key,value);commit()end
 e.DeleteResourceKvp=function(key)e.DeleteResourceKvpNoSync(key);commit()end
 local searches,serial={},0
 e.StartFindKvp=function(prefix)
  serial=serial+1;local keys={}
  for key in pairs(values)do if key:sub(1,#prefix)==prefix then keys[#keys+1]=key end end
  table.sort(keys);searches[serial]={keys=keys,index=0};return serial
 end
 e.FindKvp=function(handle)local s=assert(searches[handle]);s.index=s.index+1;return s.keys[s.index]end
 e.EndFindKvp=function(handle)assert(searches[handle]);searches[handle]=nil end
 function state.snapshot(unflushed)
  local result={};for key,value in pairs(unflushed and values or durable)do result[key]=clone(e.json.decode(value))end;return result
 end
 function state.handles()local n=0;for _ in pairs(searches)do n=n+1 end;return n end
 return state
end
