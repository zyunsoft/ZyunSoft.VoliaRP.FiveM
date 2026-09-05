namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather;

/// <summary>
/// Налаштування синхронізації погоди із WeatherAPI.
/// </summary>
internal sealed class WeatherOptions
{
	internal const string SectionName = "Service:Weather";

	public string ApiKey { get; set; } = string.Empty;

	public string ApiBaseAddress { get; set; } = "https://api.weatherapi.com/v1/";

	public string Location { get; set; } = "Kyiv,Ukraine";

	public TimeSpan SynchronizationInterval { get; set; } = TimeSpan.FromMinutes(1);

	public int RequestTimeoutMilliseconds { get; set; } = 5000;

	public TimeSpan CacheTimeToLive { get; set; } = TimeSpan.FromMinutes(45);
}
