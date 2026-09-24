namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access.Extensions;

/// <summary>
/// Реєструє політики доступу країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAccess(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CountryAccessPolicy>();

		return services;
	}
}
