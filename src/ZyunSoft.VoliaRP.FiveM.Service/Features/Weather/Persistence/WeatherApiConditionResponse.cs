using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;

/// <summary>
/// Опис умови погоди у відповіді WeatherAPI.
/// </summary>
internal sealed class WeatherApiConditionResponse
{
	public WeatherApiConditionResponse()
	{
	}

	[JsonRequired]
	[JsonPropertyName("code")]
	public int Code { get; init; }
}
