using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Extensions;

/// <summary>
/// Реєструє предмет outfit та його типізований інвентар одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOutfits(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddOperations()
			.AddPersistence();
	}
}
