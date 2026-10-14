using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Models.Extensions;

/// <summary>Реєструє моделі предметів одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModels(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddInventoryItemModel<Clothing, ClothingInventoryItemModel>(
			"clothing",
			static (clothing, _) => ClothingInventoryItemModel.FromDomain(clothing));
	}
}
