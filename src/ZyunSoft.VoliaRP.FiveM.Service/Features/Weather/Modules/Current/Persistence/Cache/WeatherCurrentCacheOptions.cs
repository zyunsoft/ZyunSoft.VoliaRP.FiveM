namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Cache;

/// <summary>
/// Налаштування строку життя кешів поточної погоди.
/// </summary>
internal sealed class WeatherCurrentCacheOptions
{
	internal const string SectionName = "Service:Weather:CurrentCache";

	public TimeSpan TimeToLive { get; set; } = TimeSpan.FromMinutes(45);
}
