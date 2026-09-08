namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Extensions;

/// <summary>
/// Реєструє workflow перевірки обмежень країни.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCountryRestriction(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CountryRestrictionWorkflow>();

		return services;
	}
}
