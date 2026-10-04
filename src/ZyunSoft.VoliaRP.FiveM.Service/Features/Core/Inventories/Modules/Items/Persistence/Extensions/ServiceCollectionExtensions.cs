namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Persistence.Extensions;

/// <summary>
/// Реєструє PostgreSQL-збереження предметів інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<IInventoryItemRepository, InventoryItemPersistence>();
	}
}
