local Tyres={minimumSpeed=15.0/3.6}
Volia.Vehicle.Tyres=Tyres
-- A cap, not a target velocity: punctures never accelerate or push the vehicle.
function Tyres.speedLimit(baseSpeed,wheelCount,puncturedCount)
 if type(baseSpeed)~='number' or baseSpeed~=baseSpeed or baseSpeed<=0 or baseSpeed==math.huge
  or type(wheelCount)~='number' or wheelCount<=0 or wheelCount%1~=0
  or type(puncturedCount)~='number' or puncturedCount%1~=0 or puncturedCount<0 or puncturedCount>wheelCount then return nil end
 if puncturedCount==0 then return nil end
 return math.max(Tyres.minimumSpeed,baseSpeed*(wheelCount-puncturedCount)/wheelCount)
end
