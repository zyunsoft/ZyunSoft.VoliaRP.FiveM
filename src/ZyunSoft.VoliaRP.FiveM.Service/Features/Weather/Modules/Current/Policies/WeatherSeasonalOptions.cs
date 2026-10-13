using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.WorldTime;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies;

/// <summary>
/// Налаштування календаря сезонної погоди.
/// </summary>
internal sealed class WeatherSeasonalOptions
{
	internal const string SectionName = WorldTimeOptions.SectionName;

	public WeatherSeasonOptions Halloween { get; set; } = new()
	{
		PeriodStart = "10-30",
		PeriodEnd = "11-02",
		NightStartHour = 18,
		NightEndHour = 6,
		NightOnly = true
	};

	public WeatherSeasonOptions Christmas { get; set; } = new()
	{
		PeriodStart = "12-24",
		PeriodEnd = "01-02",
		NightStartHour = 0,
		NightEndHour = 6,
		NightOnly = false
	};
}

/// <summary>
/// Налаштування одного сезонного погодного періоду.
/// </summary>
internal sealed class WeatherSeasonOptions
{
	public bool Enabled { get; set; } = true;

	public string PeriodStart { get; set; } = string.Empty;

	public string PeriodEnd { get; set; } = string.Empty;

	public int NightStartHour { get; set; }

	public int NightEndHour { get; set; }

	public bool NightOnly { get; set; }
}
