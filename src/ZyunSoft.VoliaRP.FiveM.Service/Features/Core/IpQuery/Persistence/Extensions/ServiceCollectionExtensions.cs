using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Cache.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля ipquery.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<IpQueryHttpClientOptions>()
			.Bind(configuration.GetSection(IpQueryHttpClientOptions.SectionName))
			.Validate(
				options => options.RequestTimeoutMilliseconds > 0,
				$"Значення налаштування '{IpQueryHttpClientOptions.SectionName}:RequestTimeoutMilliseconds' має бути більшим за нуль.")
			.ValidateOnStart();

		_ = services.AddCache(configuration);

		_ = services.AddHttpClient<IIpQueryRepository, IpQueryHttpClient>(
			(serviceProvider, client) =>
			{
				IpQueryHttpClientOptions options = serviceProvider
					.GetRequiredService<IOptions<IpQueryHttpClientOptions>>()
					.Value;

				client.BaseAddress = new Uri(IpQueryHttpClient.BaseAddress, UriKind.Absolute);
				client.Timeout = TimeSpan.FromMilliseconds(options.RequestTimeoutMilliseconds);
			});
		return services;
	}
}
