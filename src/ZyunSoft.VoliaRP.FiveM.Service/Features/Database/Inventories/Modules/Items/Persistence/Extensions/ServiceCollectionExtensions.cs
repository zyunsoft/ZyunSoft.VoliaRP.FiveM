using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<InventoryItemDefinitionCache>();
		_ = services.AddScoped<InventoryItemDefinitionPersistence>();
		_ = services.AddScoped<InventoryItemRepository, InventoryItemPersistence>();

		return services;
	}
}
