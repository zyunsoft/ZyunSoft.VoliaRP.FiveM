using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddEnsureCountryAccess();
	}
}
