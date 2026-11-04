local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local connection,screen,selected
local character={id='one',status=2}
e.Volia.ServiceClient={Server={PlayerConnection={get=function()return connection end}}}
e.Volia.UI={Screens={get=function()return screen end}}
e.Volia.Player.State={getSelectedCharacterId=function()return selected end}
r.load('server/core/player/context.lua')
local get=e.Volia.Player.Context.getPlaying
assert(get(1)==nil)
connection={characters={character}};selected='one'
assert(get(1)==nil,'A connection without a game screen is not playing')
screen={id='inventory'};assert(get(1)==nil)
screen={id='game'};selected='other';assert(get(1)==nil)
selected='one';character.status=1;assert(get(1)==nil)
character.status=2
local current,owner=get(1);assert(current==character and owner==connection)
connection={characters={{id='one',status=2}}}
assert(get(1)==connection.characters[1],'Refreshed connections must not use cached characters')
selected=nil;assert(get(1)==nil)
print('PASS: shared playing context requires connection, game screen, selected active character and follows refreshed snapshots')
