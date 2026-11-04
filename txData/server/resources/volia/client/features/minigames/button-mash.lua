local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
Volia.Minigames.register('button-mash', {
	create = function(config)
		local minimum, maximum = config.minimum or 0, config.maximum or 100
		local initial, increment, decay, timeout = config.initial or 0, config.increment, config.decay, config.timeout
		assert(finite(minimum) and finite(maximum) and maximum > minimum and finite(initial) and initial >= minimum and initial < maximum)
		assert(finite(increment) and increment > 0 and increment <= maximum-minimum and finite(decay) and decay >= 0)
		assert(timeout == nil or (finite(timeout) and timeout > 0 and timeout <= 120))
		local holdDuration, threshold = config.holdDuration, config.holdThreshold or (minimum+(maximum-minimum)*0.7)
		assert(holdDuration == nil or (finite(holdDuration) and holdDuration > 0 and holdDuration <= 120
			and finite(threshold) and threshold > minimum and threshold <= maximum and (threshold < maximum or decay == 0)
			and (timeout == nil or holdDuration <= timeout)))
		return {
			holdDuration=holdDuration, holdThreshold=holdDuration and (threshold-minimum)/(maximum-minimum)*100 or nil, heldSeconds=0,
			progress = (initial-minimum)/(maximum-minimum)*100, value=initial, time=0,
			update = function(self, delta, pressed)
				-- Count only time already spent above the threshold. A new press cannot
				-- retroactively earn time; falling below pauses the accumulated duration.
				if timeout then delta = math.min(delta, math.max(0, timeout-self.time)) end
				if holdDuration and self.value >= threshold then
					local supported = decay > 0 and math.min(delta, (self.value-threshold)/decay) or delta
					self.heldSeconds = math.min(holdDuration, self.heldSeconds + supported)
				end
				self.time = self.time + delta
				self.value = math.max(minimum, self.value - decay * delta)
				if pressed then self.value = math.min(maximum, self.value + increment) end
				self.progress = (self.value-minimum)/(maximum-minimum)*100
				if holdDuration then
					if self.heldSeconds >= holdDuration then return 'success' end
				elseif self.value >= maximum then return 'success' end
				if timeout and self.time >= timeout then return 'failure' end
			end,
		}
	end,
})
