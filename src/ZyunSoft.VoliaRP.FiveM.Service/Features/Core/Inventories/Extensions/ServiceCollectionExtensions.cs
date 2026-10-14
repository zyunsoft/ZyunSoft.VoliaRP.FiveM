using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

/// <summary>
/// Реєструє залежності фічі інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.AddSingleton(serviceProvider =>
			new InventoryItemModelFactory(serviceProvider.GetServices<IInventoryItemModelMapper>()));
		return services;
	}

	internal static IServiceCollection AddInventoryItemModel<TItem, TModel>(
		this IServiceCollection services,
		string discriminator,
		Func<TItem, InventoryItemModelFactory, TModel> map)
		where TItem : InventoryItem
		where TModel : InventoryItemModel
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentException.ThrowIfNullOrWhiteSpace(discriminator);
		ArgumentNullException.ThrowIfNull(map);

		_ = services.AddSingleton<IInventoryItemModelMapper>(
			new InventoryItemModelMapper<TItem, TModel>(discriminator, map));
		return services;
	}
}
