-- One activation owns its game resources. Invalidating it precedes feature cleanup,
-- so delayed work cannot acquire a camera or modify a replacement page.
local UI = Volia.UI
function UI.createScreenScope(id, definition, isCurrent)
	local scope = { id = id, alive = true, cleanups = {}, profile = definition.presentation }
	function scope:isCurrent()
		return self.alive and isCurrent(self)
	end
	function scope:own(dispose)
		if self.alive then
			self.cleanups[#self.cleanups + 1] = dispose
		else
			dispose()
		end
	end
	function scope:present(profile, restart)
		if not self:isCurrent() then
			return false
		end
		self.profile = profile or self.profile
		if not self.profile then
			return false
		end
		self.suspended = false
		if restart then
			Volia.Presentation.stop(id)
		end
		if not Volia.Presentation.isActive(id) and not Volia.Presentation.start(id, self.profile) then
			return false
		end
		return Volia.Presentation.update(id)
	end
	function scope:suspendPresentation()
		if not self:isCurrent() then
			return false
		end
		self.suspended = true
		Volia.Presentation.stop(id)
		return true
	end
	function scope:setVisible(visible)
		if not self:isCurrent() then
			return false
		end
		local ped = PlayerPedId()
		if ped == 0 or not DoesEntityExist(ped) then
			return false
		end
		if self.previousVisible == nil then
			self.previousVisible = IsEntityVisible(ped)
		end
		self.visible = visible
		SetEntityVisible(ped, visible, false)
		return true
	end
	function scope:activate()
		if definition.invincible then
			self.previousInvincible = GetPlayerInvincible(PlayerId())
			self:own(function()
				SetPlayerInvincible(PlayerId(), self.previousInvincible)
			end)
			SetPlayerInvincible(PlayerId(), true)
		end
		self:own(function()
			if self.previousVisible ~= nil then
				local ped = PlayerPedId()
				if ped ~= 0 and DoesEntityExist(ped) then
					SetEntityVisible(ped, self.previousVisible, false)
				end
			end
		end)
		self:own(function()
			if Volia.Presentation then
				Volia.Presentation.stop(id)
			end
		end)
		if self.profile then
			assert(Volia.Presentation.start(id, self.profile), 'Некоректний спосіб показу сторінки')
		end
		if definition.environment then
			local environment = definition.environment
			-- Register cleanup before acquisition, including partially failed activation.
			self:own(function()
				Volia.World.Time.clearPresentationOverride(id)
			end)
			self:own(function()
				Volia.World.Weather.clearPresentationOverride(id)
			end)
			Volia.World.Time.setPresentationOverride(id, table.unpack(environment.time))
			Volia.World.Weather.setPresentationOverride(id, environment.weather)
		end
	end
	function scope:needsFrame()
		return self.profile ~= nil or definition.invincible == true or self.visible ~= nil
	end
	function scope:update()
		if not self:isCurrent() then
			return
		end
		if definition.invincible then
			SetPlayerInvincible(PlayerId(), true)
		end
		if self.visible ~= nil then
			self:setVisible(self.visible)
		end
		if self.profile and not self.suspended and not Volia.Player.Spawn.isSpawning() then
			self:present()
		end
	end
	function scope:destroy()
		if not self.alive then
			return
		end
		self.alive = false
		for i = #self.cleanups, 1, -1 do
			local ok, failure = xpcall(self.cleanups[i], debug.traceback)
			if not ok then
				Volia.Logger.error(('Не вдалося звільнити ресурс сторінки %s: %s'):format(id, tostring(failure)))
			end
		end
		self.cleanups = {}
	end
	return scope
end
