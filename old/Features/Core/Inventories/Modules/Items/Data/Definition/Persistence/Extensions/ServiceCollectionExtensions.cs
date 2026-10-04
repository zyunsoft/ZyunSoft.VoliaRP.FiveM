namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності визначень предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<InventoryItemDefinitionCache>();
		_ = services.AddScoped<InventoryItemDefinitionStore>();
		_ = services.AddScoped<InventoryItemDefinitionRepository>(
			static provider => provider.GetRequiredService<InventoryItemDefinitionStore>());

		return services;
	}
}
