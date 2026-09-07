namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності визначень предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<InventoryItemDefinitionCache>();
		_ = services.AddScoped<InventoryItemDefinitionRepository, InventoryItemDefinitionPersistence>();

		return services;
	}
}
