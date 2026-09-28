using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;

/// <summary>
/// Тип опадів у нормалізованих даних погоди.
/// </summary>
[JsonConverter(typeof(JsonStringEnumConverter))]
internal enum WeatherPrecipitationType
{
	[JsonStringEnumMemberName("none")]
	None,

	[JsonStringEnumMemberName("rain")]
	Rain,

	[JsonStringEnumMemberName("snow")]
	Snow,

	[JsonStringEnumMemberName("sleet")]
	Sleet,

	[JsonStringEnumMemberName("freezing_rain")]
	FreezingRain,

	[JsonStringEnumMemberName("thunderstorm")]
	Thunderstorm
}
