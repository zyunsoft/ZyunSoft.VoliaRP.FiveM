namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess.Extensions;

/// <summary>
/// Реєструє use case перевірки доступу за країною.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEnsureCountryAccess(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<EnsureCountryAccessUseCase>();

		return services;
	}
}
