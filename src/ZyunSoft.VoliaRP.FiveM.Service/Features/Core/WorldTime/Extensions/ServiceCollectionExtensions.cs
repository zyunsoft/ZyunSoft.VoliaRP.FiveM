using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.WorldTime.Extensions;

/// <summary>
/// Реєструє джерело часу ігрового світу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddWorldTime(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<WorldTimeOptions>()
			.Bind(configuration.GetSection(WorldTimeOptions.SectionName))
			.Validate(
				options => IsValidTimeZone(options.TimeZoneId),
				$"Значення налаштування '{WorldTimeOptions.SectionName}:TimeZoneId' має бути чинним ідентифікатором часового поясу.")
			.ValidateOnStart();

		return services.AddSingleton(serviceProvider => new WorldTimeProvider(
			serviceProvider.GetRequiredService<TimeProvider>(),
			TimeZoneInfo.FindSystemTimeZoneById(
				serviceProvider.GetRequiredService<IOptions<WorldTimeOptions>>().Value.TimeZoneId)));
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
}
