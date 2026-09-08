using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Extensions;

/// <summary>
/// Реєструє залежності фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCountries(
		this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddUseCases()
			.AddPersistence()
			.AddModules();
	}
}
