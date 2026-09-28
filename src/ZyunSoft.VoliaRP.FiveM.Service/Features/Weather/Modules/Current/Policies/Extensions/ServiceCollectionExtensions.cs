using System.Globalization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies.Extensions;

/// <summary>
/// Реєструє календарні погодні політики.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPolicies(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<WeatherSeasonalOptions>()
			.Bind(configuration.GetSection(WeatherSeasonalOptions.SectionName))
			.Validate(
				options => IsValidTimeZone(options.TimeZoneId),
				$"Значення налаштування '{WeatherSeasonalOptions.SectionName}:TimeZoneId' має бути чинним ідентифікатором часового поясу.")
			.Validate(
				options => IsValidSeason(options.Halloween),
				$"Налаштування '{WeatherSeasonalOptions.SectionName}:Halloween' мають містити дати у форматі MM-dd і години від 0 до 23.")
			.Validate(
				options => IsValidSeason(options.Christmas),
				$"Налаштування '{WeatherSeasonalOptions.SectionName}:Christmas' мають містити дати у форматі MM-dd і години від 0 до 23.")
			.ValidateOnStart();

		return services.AddSingleton<WeatherSeasonalPolicy>();
	}

	private static bool IsValidTimeZone(string? timeZoneId)
	{
		if (string.IsNullOrWhiteSpace(timeZoneId))
		{
			return false;
		}

		try
		{
			_ = TimeZoneInfo.FindSystemTimeZoneById(timeZoneId);
			return true;
		}
		catch (TimeZoneNotFoundException)
		{
			return false;
		}
		catch (InvalidTimeZoneException)
		{
			return false;
		}
	}

	private static bool IsValidSeason(WeatherSeasonOptions? season)
	{
		return season is not null
			&& IsValidMonthDay(season.PeriodStart)
			&& IsValidMonthDay(season.PeriodEnd)
			&& season.NightStartHour is >= 0 and <= 23
			&& season.NightEndHour is >= 0 and <= 23;
	}

	private static bool IsValidMonthDay(string? value)
	{
		return !string.IsNullOrWhiteSpace(value)
			&& DateOnly.TryParseExact(
				$"2000-{value}",
				"yyyy-MM-dd",
				CultureInfo.InvariantCulture,
				DateTimeStyles.None,
				out _);
	}
}
