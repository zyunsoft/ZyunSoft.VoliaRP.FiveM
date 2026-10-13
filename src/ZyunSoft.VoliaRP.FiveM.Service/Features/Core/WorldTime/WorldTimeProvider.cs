namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.WorldTime;

/// <summary>
/// Повертає поточний час ігрового світу у визначеному часовому поясі.
/// </summary>
public sealed class WorldTimeProvider
{
	private readonly TimeProvider timeProvider;
	private readonly TimeZoneInfo timeZone;

	internal WorldTimeProvider(TimeProvider timeProvider, TimeZoneInfo timeZone)
	{
		ArgumentNullException.ThrowIfNull(timeProvider);
		ArgumentNullException.ThrowIfNull(timeZone);
		this.timeProvider = timeProvider;
		this.timeZone = timeZone;
	}

	public DateTimeOffset GetCurrentTime()
	{
		return TimeZoneInfo.ConvertTime(timeProvider.GetUtcNow(), timeZone);
	}
}
