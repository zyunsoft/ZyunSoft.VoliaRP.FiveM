Volia=Volia or {};Volia.Player=Volia.Player or {}
local Actions={};Volia.Player.Actions=Actions
local rules={}
function Actions.register(owner,rule)
 assert(type(owner)=='string' and not rules[owner] and type(rule)=='function','Invalid action policy')
 rules[owner]=rule
 return function()if rules[owner]==rule then rules[owner]=nil end end
end
function Actions.allows(action,context)
 for _,rule in pairs(rules) do
  local ok,allowed=pcall(rule,action,context or {})
  if not ok or allowed~=true then return false end
 end
 return true
end
