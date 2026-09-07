namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<InventoryCache>();
		_ = services.AddScoped<InventoryRepository, InventoryPersistence>();

		return services;
	}
}
