-- Vehicle Feature owns bounded placement searches; callers own authorization and lifetime.
local Vehicle = Volia.Vehicle
local function yes(value) return value == true or value == 1 end
local function finite(value) return type(value)=='number' and value==value and math.abs(value)<math.huge end
function Vehicle.findFlipPlacement(vehicle, current)
	local origin=GetEntityCoords(vehicle)
	local heading=GetEntityHeading(vehicle)
	local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
	if not origin or not minimum or not maximum or not finite(heading) then return end
	for _,axis in ipairs({'x','y','z'}) do
		if not finite(origin[axis]) or not finite(minimum[axis]) or not finite(maximum[axis]) or minimum[axis]>=maximum[axis] then return end
	end
	local height=maximum.z-minimum.z
	if height<=0 or height>10 or maximum.x<=minimum.x or maximum.y<=minimum.y then return end
	local angle=math.rad(heading)
	local cosine,sine=math.cos(angle),math.sin(angle)
	local started=GetGameTimer()
	local deadline=Vehicle.flipPlacementSearchMilliseconds
	local nearbyStreamed=false
	local function alive()
		return current() and Volia.Clock.elapsed(started)<deadline
	end
	local function point(x,y,dx,dy)
		return origin.x+dx+x*cosine-y*sine,origin.y+dy+x*sine+y*cosine
	end
	local function probe(handle)
		local before=GetGameTimer()
		while alive() and Volia.Clock.elapsed(before)<150 do
			local status,hit,position,normal=GetShapeTestResult(handle)
			if status==2 then return yes(hit),position,normal end
			if status==0 then return end
			Wait(0)
		end
	end
	local function pedsClear(target,base)
		for _,ped in ipairs(GetGamePool('CPed')) do
			if yes(DoesEntityExist(ped)) and GetVehiclePedIsIn(ped,false)~=vehicle then
				local p=GetEntityCoords(ped)
				local x,y=p.x-target.x,p.y-target.y
				local localX,localY=x*cosine+y*sine,-x*sine+y*cosine
				if localX>=minimum.x-0.4 and localX<=maximum.x+0.4 and localY>=minimum.y-0.4 and localY<=maximum.y+0.4
					and p.z>=base+minimum.z-1 and p.z<=target.z+maximum.z+1 then return false end
			end
		end
		return true
	end
	local function candidate(dx,dy,lift,roadHeading,referenceZ,terrainSearch)
		if not alive() then return end
		local candidateHeading=roadHeading or heading
		cosine,sine=math.cos(math.rad(candidateHeading)),math.sin(math.rad(candidateHeading))
		local probeZ=referenceZ or origin.z
		-- A nearby mountain shelf can be above the overturned car. Include the
		-- rise of a supported incline across both distance and vehicle footprint.
		local nearbyReach=math.min(Vehicle.flipPlacementMaximumHeightDifference,
			2.0+0.5*(math.sqrt(dx*dx+dy*dy)+math.sqrt((maximum.x-minimum.x)^2+(maximum.y-minimum.y)^2)))
		local probeTop=terrainSearch and origin.z+Vehicle.flipPlacementMaximumHeightDifference
			or probeZ+(referenceZ and math.max(2.0,(maximum.x-minimum.x+maximum.y-minimum.y)*0.25) or nearbyReach)
		local probeBottom=terrainSearch and origin.z-Vehicle.flipPlacementMaximumHeightDifference-height or probeZ-height-(referenceZ and 2.0 or nearbyReach)
		RequestCollisionAtCoord(origin.x+dx,origin.y+dy,referenceZ or origin.z)
		-- The local footprint shares the streamed area around the original car.
		-- Farther rescue points still get their own collision-streaming frame.
		if not nearbyStreamed or dx*dx+dy*dy>Vehicle.flipPlacementLocalSearchRadius^2 then
			Wait(0);nearbyStreamed=true
		end
		if not alive()then return end
		local handles={}
		for _,offset in ipairs({{0,0},{minimum.x,minimum.y},{maximum.x,minimum.y},{minimum.x,maximum.y},{maximum.x,maximum.y}}) do
			local x,y=point(offset[1],offset[2],dx,dy)
			handles[#handles+1]={localX=offset[1],localY=offset[2],x=x,y=y,handle=StartShapeTestLosProbe(x,y,probeTop,x,y,probeBottom,17,vehicle,7)}
		end
		local ground
		local supported=true
		for _,sample in ipairs(handles) do
			local hit,position,normal=probe(sample.handle)
			if not hit or not position or not finite(position.z) or not normal or not finite(normal.z) or normal.z<0.65 then
				supported=false
			else
				local water,waterZ=GetWaterHeightNoWaves(sample.x,sample.y,position.z+1.0)
				if yes(water) and (not finite(waterZ) or waterZ>position.z+0.05) then supported=false end
				sample.z=position.z
				ground=math.max(ground or position.z,position.z)
			end
		end
		if not supported then return end
		-- A continuous incline is valid terrain. A ledge, wall or isolated rock
		-- under only part of the footprint must never count as a support plane.
		local width,length=maximum.x-minimum.x,maximum.y-minimum.y
		local gx=(handles[3].z+handles[5].z-handles[2].z-handles[4].z)/(2*width)
		local gy=(handles[4].z+handles[5].z-handles[2].z-handles[3].z)/(2*length)
		if 1/math.sqrt(1+gx*gx+gy*gy)<0.9 then return end
		if referenceZ and math.abs(handles[1].z-referenceZ)>1.5 then return end
		local centerZ=(handles[2].z+handles[3].z+handles[4].z+handles[5].z)/4
		for _,sample in ipairs(handles)do
			local expected=centerZ+gx*(sample.localX-(minimum.x+maximum.x)/2)+gy*(sample.localY-(minimum.y+maximum.y)/2)
			if math.abs(sample.z-expected)>0.35 then return end
		end
		local base=ground-minimum.z+0.15
		local x,y=point((minimum.x+maximum.x)/2,(minimum.y+maximum.y)/2,dx,dy)
		-- Launch the clearance probes together so each candidate costs one physics
		-- round trip instead of one round trip per lift height.
		local clearances={}
		for step=0,math.ceil(lift/0.35) do
			if not alive() then return end
			local target={x=origin.x+dx,y=origin.y+dy,z=base+math.min(lift,step*0.35),heading=candidateHeading}
			if math.abs(target.z-origin.z)>Vehicle.flipPlacementMaximumHeightDifference then break end
			clearances[#clearances+1]={target=target,handle=StartShapeTestBox(x,y,target.z+(minimum.z+maximum.z)/2,
				maximum.x-minimum.x+0.08,maximum.y-minimum.y+0.08,height,0.0,0.0,candidateHeading,2,19,vehicle,7)}
		end
		for _,clearance in ipairs(clearances) do
			local target=clearance.target
			local blocked=probe(clearance.handle)
			if blocked==false and pedsClear(target,base) and alive() then
				-- An elevated pose must not drop onto another vehicle below it.
				local bottom,top=base+minimum.z,target.z+maximum.z
				local vehicleBelow=probe(StartShapeTestBox(x,y,(bottom+top)/2,
					maximum.x-minimum.x+0.08,maximum.y-minimum.y+0.08,top-bottom,
					0.0,0.0,candidateHeading,2,2,vehicle,7))
				if vehicleBelow==false and pedsClear(target,base) and alive() then return target end
			end
		end
	end
	local target=candidate(0,0,Vehicle.flipPlacementLift)
	if target then return target,origin end
	-- Local terrain and road rescue points share one distance-ordered queue.
	-- A phase deadline must never skip unvisited nearby shelves on a hillside.
	if not alive() then return end
	local nodes={}
	local seen={}
	for index=1,24 do
		local ok,found,position,nodeHeading=pcall(GetNthClosestVehicleNodeWithHeading,origin.x,origin.y,origin.z,index,0,1.0,3.0)
		if ok and yes(found) and position and finite(position.x) and finite(position.y) and finite(position.z) and finite(nodeHeading) then
			local dx,dy,dz=position.x-origin.x,position.y-origin.y,position.z-origin.z
			if dx*dx+dy*dy<=Vehicle.flipPlacementSearchRadius^2 and math.abs(dz)<=Vehicle.flipPlacementMaximumHeightDifference then
				local key=('%d:%d:%d'):format(math.floor(position.x/2),math.floor(position.y/2),math.floor(position.z/2))
				if not seen[key]then
					seen[key]=true
					nodes[#nodes+1]={dx=dx,dy=dy,z=position.z,heading=nodeHeading,distance=dx*dx+dy*dy}
				end
			end
		end
	end
	for radius=1,Vehicle.flipPlacementLocalSearchRadius do
		for sector=0,7 do
			local direction=sector*math.pi/4
			nodes[#nodes+1]={dx=radius*math.cos(direction),dy=radius*math.sin(direction),
				heading=heading,distance=radius*radius,localTerrain=true,sector=sector}
		end
	end
	-- Off-road rescue is independent of road-node availability. Both kinds of
	-- candidates share the same ordered search, authorization bounds and deadline.
	for radius=Vehicle.flipPlacementLocalSearchRadius+4,Vehicle.flipPlacementSearchRadius,4 do
		for sector=0,7 do
			local angle=sector*math.pi/4
			nodes[#nodes+1]={dx=radius*math.cos(angle),dy=radius*math.sin(angle),terrain=true,
				heading=heading,distance=radius*radius}
		end
	end
	table.sort(nodes,function(a,b)
		if a.distance~=b.distance then return a.distance<b.distance end
		local aKind=a.localTerrain and 2 or a.terrain and 3 or 1
		local bKind=b.localTerrain and 2 or b.terrain and 3 or 1
		if aKind~=bKind then return aKind<bKind end
		if a.localTerrain then return a.sector<b.sector end
		if a.dx~=b.dx then return a.dx<b.dx end
		return a.dy<b.dy
	end)
	for index,node in ipairs(nodes) do
		if not alive() then return end
		target=candidate(node.dx,node.dy,0.35,node.heading,node.z,node.terrain)
		if target then return target,origin end
		if index%8==0 then Wait(0) end
	end

end
