using Microsoft.Extensions.Configuration;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Extensions;

/// <summary>
/// Реєструє залежності кешу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає Redis і налаштування кешу.
	/// </summary>
	public static IServiceCollection AddCacheDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<CacheOptions>()
			.Bind(configuration.GetSection(CacheOptions.SectionName));

		return services.AddRedisDependencies(configuration);
	}
}
