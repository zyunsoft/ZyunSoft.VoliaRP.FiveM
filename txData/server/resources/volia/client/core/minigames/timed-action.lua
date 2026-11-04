-- Automatic actions share cancellation, input ownership and presentation with
-- the interaction registry. They never read a gameplay button to earn progress.
Volia.Minigames.register('timed-action', {
	input = false,
	create = function(config)
		local duration = config.durationMs
		assert(type(duration)=='number' and duration==duration and duration>0 and duration<=120000)
		return {
			progress=0, elapsed=0,
			update=function(self,delta)
				self.elapsed=math.min(duration,self.elapsed+delta*1000)
				self.progress=self.elapsed/duration*100
				if self.elapsed>=duration then return 'success' end
			end,
		}
	end,
})
