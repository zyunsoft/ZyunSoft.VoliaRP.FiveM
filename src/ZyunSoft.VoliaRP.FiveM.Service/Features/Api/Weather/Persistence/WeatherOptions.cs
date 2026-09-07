namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

/// <summary>
/// Спільні налаштування доступу до WeatherAPI.
/// </summary>
internal sealed class WeatherOptions
{
	internal const string SectionName = "Service:Weather";

	public string ApiKey { get; set; } = string.Empty;

	public string Location { get; set; } = "Kyiv,Ukraine";

	public int RequestTimeoutMilliseconds { get; set; } = 5000;
}
