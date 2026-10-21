namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Cache.Extensions;

/// <summary>Реєструє Redis-кеш повітряних тривог.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCache(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<AirAlertCacheOptions>()
			.Bind(configuration.GetSection(AirAlertCacheOptions.SectionName))
			.Validate(
				static options => options.TimeToLive >= TimeSpan.FromMinutes(1),
				$"'{AirAlertCacheOptions.SectionName}:TimeToLive' має бути щонайменше 1 хвилина.")
			.ValidateOnStart();

		return services.AddSingleton<AirAlertCache>();
	}
}
