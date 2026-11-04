local Tyres=Volia.Vehicle.Tyres
-- GTA tyre IDs identify bone positions, not indices in FiveM's CWheel array.
-- Bikes reuse LF/LR; aliases 6/7 must not count those wheels a second time.
local wheels={
 {id=0,bone='wheel_lf'},{id=1,bone='wheel_rf'},
 {id=2,bone='wheel_lm1'},{id=3,bone='wheel_rm1'},
 {id=4,bone='wheel_lr'},{id=5,bone='wheel_rr'},
}
local function yes(value)return value==true or value==1 end
function Tyres.count(vehicle)
 local total=GetVehicleNumberOfWheels(vehicle)
 if type(total)~='number' or total<=0 or total%1~=0 then return nil end
 local punctured=0
 for _,wheel in ipairs(wheels) do
  if GetEntityBoneIndexByName(vehicle,wheel.bone)~=-1
   and (yes(IsVehicleTyreBurst(vehicle,wheel.id,false)) or yes(IsVehicleTyreBurst(vehicle,wheel.id,true))) then
   punctured=punctured+1
  end
 end
 return total,punctured
end
Volia.Vehicle.SpeedLimits.register('punctured-tyres',function(context)
 local total,punctured=Tyres.count(context.vehicle)
 return Tyres.speedLimit(context.baseSpeed,total,punctured)
end)
