using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;

/// <summary>
/// Перекладає коди умов WeatherAPI у погодні категорії та пресети FiveM.
/// </summary>
internal static class WeatherApiConditionMapper
{
	private static readonly HashSet<int> ThunderstormCodes = [1087, 1273, 1276];
	private static readonly HashSet<int> SnowCodes =
	[
		1066, 1114, 1117, 1210, 1213, 1216, 1219, 1222, 1225,
		1255, 1258, 1279, 1282
	];
	private static readonly HashSet<int> SleetCodes =
	[
		1069, 1204, 1207, 1237, 1249, 1252, 1261, 1264
	];
	private static readonly HashSet<int> FreezingPrecipitationCodes = [1072, 1168, 1171, 1198, 1201];
	private static readonly HashSet<int> RainCodes =
	[
		1063, 1150, 1153, 1180, 1183, 1186, 1189, 1192, 1195, 1240,
		1243, 1246
	];
	private static readonly HashSet<int> FogCodes = [1030, 1135, 1147];
	private static readonly HashSet<int> SmogCodes =
	[
		1012, 1015, 1018, 1021, 1024, 1027, 1033, 1036, 1039, 1042, 1045, 1048
	];

	public static WeatherPrecipitationType GetPrecipitationType(int code)
	{
		if (SnowCodes.Contains(code))
		{
			return WeatherPrecipitationType.Snow;
		}

		if (SleetCodes.Contains(code))
		{
			return WeatherPrecipitationType.Sleet;
		}

		if (ThunderstormCodes.Contains(code))
		{
			return WeatherPrecipitationType.Thunderstorm;
		}

		if (FreezingPrecipitationCodes.Contains(code))
		{
			return WeatherPrecipitationType.FreezingRain;
		}

		return RainCodes.Contains(code)
			? WeatherPrecipitationType.Rain
			: WeatherPrecipitationType.None;
	}

	public static WeatherPreset GetPreset(int code, double visibilityKilometers)
	{
		if (code is 1279 or 1282 or 1117)
		{
			return WeatherPreset.Blizzard;
		}

		if (ThunderstormCodes.Contains(code))
		{
			return WeatherPreset.Thunder;
		}

		if (SnowCodes.Contains(code) || SleetCodes.Contains(code))
		{
			return code is 1069 or 1210 or 1213 or 1255 or 1249 or 1261
				? WeatherPreset.SnowLight
				: WeatherPreset.Snow;
		}

		if (RainCodes.Contains(code) || FreezingPrecipitationCodes.Contains(code))
		{
			return WeatherPreset.Rain;
		}

		if (FogCodes.Contains(code))
		{
			return WeatherPreset.Foggy;
		}

		if (SmogCodes.Contains(code))
		{
			return WeatherPreset.Smog;
		}

		if (IsLowVisibility(visibilityKilometers))
		{
			return WeatherPreset.Foggy;
		}

		return code switch
		{
			1009 => WeatherPreset.Overcast,
			1003 or 1006 => WeatherPreset.Clouds,
			1000 => WeatherPreset.ExtraSunny,
			_ => WeatherPreset.Clear
		};
	}

	public static double CalculateRainLevel(
		int conditionCode,
		double precipitationMillimeters,
		bool isRain)
	{
		if (!isRain)
		{
			return 0d;
		}

		var conditionBaseline = conditionCode switch
		{
			1276 or 1246 or 1243 or 1195 => 0.8d,
			1273 or 1240 or 1189 or 1186 or 1201 or 1207 => 0.45d,
			1087 => 0.55d,
			_ => 0.15d
		};

		return Math.Clamp(Math.Max(conditionBaseline, precipitationMillimeters / 8d), 0d, 1d);
	}

	private static bool IsLowVisibility(double visibilityKilometers)
	{
		return visibilityKilometers is > 0d and < 1d;
	}
}
