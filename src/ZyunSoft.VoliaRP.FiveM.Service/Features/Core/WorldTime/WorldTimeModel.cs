namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.WorldTime;

/// <summary>
/// Поточні компоненти календарної дати й часу ігрового світу.
/// </summary>
public sealed class WorldTimeModel
{
	public required long UnixTimeMilliseconds { get; init; }

	public required int UtcOffsetMinutes { get; init; }

	public required int Year { get; init; }

	public required int Month { get; init; }

	public required int Day { get; init; }

	public required int Hour { get; init; }

	public required int Minute { get; init; }

	public required int Second { get; init; }

	public required int Millisecond { get; init; }

	public static WorldTimeModel From(DateTimeOffset time)
	{
		return new WorldTimeModel
		{
			UnixTimeMilliseconds = time.ToUnixTimeMilliseconds(),
			UtcOffsetMinutes = checked((int)time.Offset.TotalMinutes),
			Year = time.Year,
			Month = time.Month,
			Day = time.Day,
			Hour = time.Hour,
			Minute = time.Minute,
			Second = time.Second,
			Millisecond = time.Millisecond
		};
	}
}
