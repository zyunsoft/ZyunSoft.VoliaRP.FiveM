local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();r.load('shared/core/clock.lua')
local clock=r.env.Volia.Clock
assert(clock.elapsed(4294967290,5)==11)
assert(clock.elapsed(2147483640,-2147483646)==10,'Signed native timer wrapping is modular too')
r.now=7;assert(clock.elapsed(4294967290)==13)
print('PASS: shared monotonic elapsed time, signed/unsigned wrap and current clock')
