namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.CountryAccess.Extensions;

/// <summary>
/// Реєструє workflow перевірки доступу за країною.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCountryAccess(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CountryAccessWorkflow>();

		return services;
	}
}
