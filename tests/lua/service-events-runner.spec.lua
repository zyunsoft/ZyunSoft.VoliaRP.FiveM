local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={polls={},dispatched=0,acks=0}
 e.Volia.ServiceClient={Core={Config={eventsPollRetryDelayMilliseconds=50,eventsStartupDelayMilliseconds=10,requestTimeoutMilliseconds=200,eventsPollIntervalMilliseconds=100,eventsPollTake=1,eventsPollLeaseSeconds=30},Errors={describe=function(value)return value.message or value.code end,create=function(code,message)return {code=code,message=message}end}},Server={Events={
 poll=function(_,done)s.polls[#s.polls+1]=done end,
 dispatch=function(_,done)s.dispatched=s.dispatched+1;if s.deferDispatch then s.dispatch=done else done(nil)end end,
 acknowledge=function(_,done)s.acks=s.acks+1;done({})end}}}
 r.load('server/core/service/events/runner.lua');s.runner=e.Volia.ServiceClient.Server.Events.Runner
 return r,e,s
end
local r,e,s=fixture();s.runner.start();s.runner.start();r.advance(10);assert(#s.polls==1)
s.runner.stop();s.runner.start();r.advance(10);assert(#s.polls==2)
s.polls[1]({events={{id=1}}});s.polls[2]({events={}});r.advance(100)
assert(#s.polls==3 and s.dispatched==0,'Cancelled runner cannot resume or dispatch a late poll')
s.runner.stop();r.advance(500);assert(#s.polls==3 and not s.runner.isRunning())
r,e,s=fixture();s.runner.start();r.advance(10);s.deferDispatch=true;s.polls[1]({events={{id=2}}});r.advance(1)
assert(s.dispatched==1);s.runner.stop();s.dispatch(nil);r.advance(300)
assert(s.acks==0,'Stopped dispatcher cannot acknowledge an unfinished event')
r,e,s=fixture();s.runner.start();r.advance(210);assert(#s.polls==1);r.advance(50);assert(#s.polls==2,'Timeout enters bounded backoff')
s.polls[1]({events={{id=3}}});s.polls[2]({events={}});r.advance(1);assert(s.dispatched==0,'Late timeout response is ignored')
s.runner.stop();r.advance(101);assert(next(r.timers)==nil,'Stop releases the promise timeout')
r,e,s=fixture();local polls=e.Volia.ServiceClient.Server.Events
local a=0
polls.poll=function()a=a+1;error('poll exception')end
s.runner.start();r.advance(10);r.advance(50)
assert(a==2 and s.runner.isRunning(),'A thrown request enters retry rather than killing the worker')
s.runner.stop()
print('PASS: event runner promises, single generation, cancellation, late responses, acknowledgement and timeout')
