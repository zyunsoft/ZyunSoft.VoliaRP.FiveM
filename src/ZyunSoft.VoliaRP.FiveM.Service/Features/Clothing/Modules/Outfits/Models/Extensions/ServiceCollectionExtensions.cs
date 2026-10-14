using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Models.Extensions;

/// <summary>Реєструє моделі аутфітів як предметів інвентаря.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModels(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddInventoryItemModel<ClothingOutfit, ClothingOutfitInventoryModel>(
			"outfit",
			static (outfit, factory) => ClothingOutfitInventoryModel.FromDomain(outfit, factory));
	}
}
