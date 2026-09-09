namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence.Extensions;

/// <summary>
/// Реєструє persistence вмісту інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryContentStore>();

		return services;
	}
}
