using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;

/// <summary>
/// Тип погоди, який підтримує ігровий клієнт FiveM.
/// </summary>
[JsonConverter(typeof(JsonStringEnumConverter))]
public enum WeatherType
{
	[JsonStringEnumMemberName("CLEAR")]
	Clear,

	[JsonStringEnumMemberName("EXTRASUNNY")]
	ExtraSunny,

	[JsonStringEnumMemberName("CLOUDS")]
	Clouds,

	[JsonStringEnumMemberName("OVERCAST")]
	Overcast,

	[JsonStringEnumMemberName("RAIN")]
	Rain,

	[JsonStringEnumMemberName("THUNDER")]
	Thunder,

	[JsonStringEnumMemberName("SMOG")]
	Smog,

	[JsonStringEnumMemberName("FOGGY")]
	Foggy,

	[JsonStringEnumMemberName("SNOW")]
	Snow,

	[JsonStringEnumMemberName("SNOWLIGHT")]
	SnowLight,

	[JsonStringEnumMemberName("BLIZZARD")]
	Blizzard,

	[JsonStringEnumMemberName("XMAS")]
	Christmas,

	[JsonStringEnumMemberName("HALLOWEEN")]
	Halloween,

	[JsonStringEnumMemberName("RAIN_HALLOWEEN")]
	HalloweenRain,

	[JsonStringEnumMemberName("SNOW_HALLOWEEN")]
	HalloweenSnow
}
