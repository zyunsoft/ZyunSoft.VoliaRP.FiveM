using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Models.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Extensions;

/// <summary>
/// Реєструє залежності фічі одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddClothing(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddModels()
			.AddClothingPersistence()
			.AddClothingOperations()
			.AddModules();
	}
}
