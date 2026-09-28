namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Cache.Extensions;

/// <summary>
/// Реєструє кеш результатів ipquery.io.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCache(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<IpQueryCacheOptions>()
			.Bind(configuration.GetSection(IpQueryCacheOptions.SectionName))
			.Validate(
				options => options.TimeToLive > TimeSpan.Zero,
				$"Значення налаштування '{IpQueryCacheOptions.SectionName}:TimeToLive' має бути більшим за нуль.")
			.ValidateOnStart();

		_ = services.AddSingleton<IpQueryCache>();

		return services;
	}
}
