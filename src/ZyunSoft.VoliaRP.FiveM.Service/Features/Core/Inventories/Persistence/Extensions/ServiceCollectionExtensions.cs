namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence.Extensions;

/// <summary>Реєструє PostgreSQL-збереження інвентарів.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IInventoryRepository, InventoryPersistence>();
	}
}
