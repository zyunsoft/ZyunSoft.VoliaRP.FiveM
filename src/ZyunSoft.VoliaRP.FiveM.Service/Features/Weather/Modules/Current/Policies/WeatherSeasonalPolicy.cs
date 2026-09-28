using System.Globalization;

using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies;

/// <summary>
/// Автоматично створює узгоджений погодний профіль для активного сезону.
/// </summary>
internal sealed class WeatherSeasonalPolicy(
	IOptions<WeatherSeasonalOptions> seasonalOptions,
	TimeProvider timeProvider)
{
	private readonly WeatherSeasonalOptions options = seasonalOptions.Value;
	private readonly TimeZoneInfo timeZone = TimeZoneInfo.FindSystemTimeZoneById(
		seasonalOptions.Value.TimeZoneId);

	public WeatherCurrent Apply(WeatherCurrentObservation observation, WeatherCurrent current)
	{
		ArgumentNullException.ThrowIfNull(observation);
		ArgumentNullException.ThrowIfNull(current);

		DateTime localNow = TimeZoneInfo.ConvertTime(timeProvider.GetUtcNow(), timeZone).DateTime;

		if (IsActive(options.Christmas, localNow))
		{
			return ApplyChristmas(current);
		}

		if (IsActive(options.Halloween, localNow))
		{
			return ApplyHalloween(observation, current);
		}

		return current;
	}

	private static WeatherCurrent ApplyChristmas(WeatherCurrent current)
	{
		return current with
		{
			WeatherType = WeatherPreset.Christmas,
			RainLevel = 0d,
			SnowLevel = 1d,
			CloudsAlpha = Math.Max(current.CloudsAlpha, 0.7d),
			ForcePedFootstepsTracks = true,
			ForceVehicleTrails = true,
			TemperatureCelsius = Math.Min(current.TemperatureCelsius, 0d),
			FeelsLikeCelsius = Math.Min(current.FeelsLikeCelsius, 0d)
		};
	}

	private static WeatherCurrent ApplyHalloween(
		WeatherCurrentObservation observation,
		WeatherCurrent current)
	{
		var isSnow = observation.PrecipitationType is WeatherPrecipitationType.Snow
			or WeatherPrecipitationType.Sleet;
		var isRain = observation.PrecipitationType is WeatherPrecipitationType.Rain
			or WeatherPrecipitationType.FreezingRain
			or WeatherPrecipitationType.Thunderstorm;
		var hasSnowCover = isSnow && current.TemperatureCelsius <= 3d;

		return current with
		{
			WeatherType = isSnow
				? WeatherPreset.SnowHalloween
				: isRain
					? WeatherPreset.RainHalloween
					: WeatherPreset.Halloween,
			RainLevel = isRain ? current.RainLevel : 0d,
			SnowLevel = isSnow ? current.SnowLevel : 0d,
			CloudsAlpha = (isSnow || isRain)
				? Math.Max(current.CloudsAlpha, 0.7d)
				: current.CloudsAlpha,
			ForcePedFootstepsTracks = hasSnowCover,
			ForceVehicleTrails = hasSnowCover
		};
	}

	private static bool IsActive(WeatherSeasonOptions season, DateTime localNow)
	{
		if (!season.Enabled
			|| !TryParseMonthDay(season.PeriodStart, out var startMonth, out var startDay)
			|| !TryParseMonthDay(season.PeriodEnd, out var endMonth, out var endDay))
		{
			return false;
		}

		DateTime today = localNow.Date;
		TimeOnly currentTime = TimeOnly.FromDateTime(localNow);
		for (var startYear = localNow.Year - 1; startYear <= localNow.Year; startYear++)
		{
			var endYear = endMonth < startMonth
				|| (endMonth == startMonth && endDay <= startDay)
				? startYear + 1
				: startYear;

			if (!TryCreateDate(startYear, startMonth, startDay, out DateTime startDate)
				|| !TryCreateDate(endYear, endMonth, endDay, out DateTime endDate))
			{
				continue;
			}

			DateTime periodStart = startDate.AddHours(season.NightStartHour);
			DateTime periodEnd = endDate.AddHours(season.NightEndHour);
			if (today < periodStart.Date || today > periodEnd.Date
				|| (today == periodStart.Date && localNow < periodStart)
				|| (today == periodEnd.Date && localNow >= periodEnd))
			{
				continue;
			}

			if (!season.NightOnly)
			{
				return true;
			}

			return season.NightStartHour > season.NightEndHour
				? currentTime.Hour >= season.NightStartHour || currentTime.Hour < season.NightEndHour
				: currentTime.Hour >= season.NightStartHour && currentTime.Hour < season.NightEndHour;
		}

		return false;
	}

	private static bool TryParseMonthDay(string value, out int month, out int day)
	{
		if (DateOnly.TryParseExact(
			$"2000-{value}",
			"yyyy-MM-dd",
			CultureInfo.InvariantCulture,
			DateTimeStyles.None,
			out DateOnly date))
		{
			month = date.Month;
			day = date.Day;
			return true;
		}

		month = 0;
		day = 0;
		return false;
	}

	private static bool TryCreateDate(int year, int month, int day, out DateTime date)
	{
		try
		{
			date = new DateTime(year, month, day);
			return true;
		}
		catch (ArgumentOutOfRangeException)
		{
			date = default;
			return false;
		}
	}
}
