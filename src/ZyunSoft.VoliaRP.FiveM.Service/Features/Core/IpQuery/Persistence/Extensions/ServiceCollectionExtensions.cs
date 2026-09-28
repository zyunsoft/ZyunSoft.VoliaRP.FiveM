namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля ipquery.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddHttpClient<IIpQueryRepository, IpQueryHttpClient>(
			(_, client) =>
			{
				client.BaseAddress = new Uri(IpQueryHttpClient.BaseAddress, UriKind.Absolute);
				client.Timeout = IpQueryHttpClient.RequestTimeout;
			});

		_ = services.AddSingleton<IpQueryCache>();

		return services;
	}
}
