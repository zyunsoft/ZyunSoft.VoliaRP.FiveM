Volia = Volia or {}
-- Duration measurements must survive the native 32-bit game timer wrapping.
-- Wall-clock timestamps (service/API dates) deliberately use a different clock.
Volia.Clock = {}
function Volia.Clock.elapsed(startedAt, now)
	return ((now or GetGameTimer())-startedAt)%4294967296
end
