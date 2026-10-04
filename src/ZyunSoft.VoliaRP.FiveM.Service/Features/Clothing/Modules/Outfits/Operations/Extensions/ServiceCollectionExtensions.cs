using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Create.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Garment.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Extensions;

/// <summary>
/// Реєструє операції створення та наповнення outfit.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddCreate()
			.AddGarment();
	}
}
