using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Klimenko.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Extensions;

/// <summary>Реєструє джерело повітряних тривог через Ubilling.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUbilling(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<UbillingOptions>()
			.Bind(configuration.GetSection(UbillingOptions.SectionName))
			.Validate(
				static options => options.RequestTimeoutMilliseconds is >= 500 and <= 30_000
					&& Uri.TryCreate(options.BaseAddress, UriKind.Absolute, out Uri? uri)
					&& (uri.Scheme == Uri.UriSchemeHttp || uri.Scheme == Uri.UriSchemeHttps),
				$"'{UbillingOptions.SectionName}' містить некоректну адресу або timeout.")
			.ValidateOnStart();

		return services.AddKlimenko();
	}

	internal static IServiceCollection AddUbillingHttpClient<TClient>(this IServiceCollection services)
		where TClient : class, IAirAlertProvider
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddHttpClient<TClient>((serviceProvider, client) =>
		{
			UbillingOptions options = serviceProvider.GetRequiredService<IOptions<UbillingOptions>>().Value;
			client.BaseAddress = new Uri(options.BaseAddress, UriKind.Absolute);
			client.Timeout = TimeSpan.FromMilliseconds(options.RequestTimeoutMilliseconds);
		});

		return services.AddTransient<IAirAlertProvider>(serviceProvider =>
			serviceProvider.GetRequiredService<TClient>());
	}
}
