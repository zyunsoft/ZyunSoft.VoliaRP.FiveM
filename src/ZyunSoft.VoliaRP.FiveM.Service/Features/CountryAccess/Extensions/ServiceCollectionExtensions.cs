using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.IpQuery;
using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Extensions;

/// <summary>
/// Реєструє залежності фічі country access.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCountryAccessDependencies(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<CountryAccessOptions>()
			.Bind(configuration.GetSection(CountryAccessOptions.SectionName));

		_ = services.AddHttpClient<CountryResolver, IpQueryCountryResolver>(
			(serviceProvider, client) =>
			{
				CountryAccessOptions options = serviceProvider
					.GetRequiredService<IOptions<CountryAccessOptions>>()
					.Value;

				client.BaseAddress = new Uri(options.IpQueryBaseAddress, UriKind.Absolute);
				client.Timeout = TimeSpan.FromMilliseconds(options.IpQueryTimeoutMilliseconds);
			});

		_ = services.AddScoped<CountryAccessPolicy>();

		return services.AddPersistenceDependencies();
	}
}
