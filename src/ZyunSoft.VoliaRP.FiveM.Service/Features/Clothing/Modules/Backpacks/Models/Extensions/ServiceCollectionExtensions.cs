using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Models.Extensions;

/// <summary>Реєструє моделі предметів-рюкзаків.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModels(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddInventoryItemModel<ClothingBackpack, ClothingBackpackInventoryModel>(
			"backpack",
			static (backpack, factory) => ClothingBackpackInventoryModel.FromDomain(backpack, factory));
	}
}
