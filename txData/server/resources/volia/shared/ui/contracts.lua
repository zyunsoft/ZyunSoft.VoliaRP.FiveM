Volia = Volia or {}
Volia.UI = Volia.UI or {}

local source = assert(LoadResourceFile(GetCurrentResourceName(), 'shared/ui/contracts.json'), 'Missing UI contracts')
local contracts = json.decode(source)
assert(type(contracts) == 'table' and contracts.version == 1 and type(contracts.screens) == 'table', 'Invalid UI contracts')
Volia.UI.Contracts = contracts
