using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;

/// <summary>
/// Нормалізований опис стану погоди.
/// </summary>
[JsonConverter(typeof(JsonStringEnumConverter))]
public enum WeatherCondition
{
	[JsonStringEnumMemberName("clear")]
	Clear,

	[JsonStringEnumMemberName("clouds")]
	Clouds,

	[JsonStringEnumMemberName("rain")]
	Rain,

	[JsonStringEnumMemberName("snow")]
	Snow,

	[JsonStringEnumMemberName("sleet")]
	Sleet,

	[JsonStringEnumMemberName("fog")]
	Fog,

	[JsonStringEnumMemberName("thunderstorm")]
	Thunderstorm,

	[JsonStringEnumMemberName("thunder_snow")]
	ThunderSnow
}
