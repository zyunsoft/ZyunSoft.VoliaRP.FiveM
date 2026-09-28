using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;

/// <summary>
/// Вбудований пресет погоди, який можна передати ігровим native-викликам FiveM.
/// </summary>
[JsonConverter(typeof(JsonStringEnumConverter))]
public enum WeatherPreset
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
	RainHalloween,

	[JsonStringEnumMemberName("SNOW_HALLOWEEN")]
	SnowHalloween
}
