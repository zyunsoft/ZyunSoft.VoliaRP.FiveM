namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності екземплярів предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemInstanceRepository, InventoryItemInstancePersistence>();

		return services;
	}
}
