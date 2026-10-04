using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Repositories;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence.Extensions;

/// <summary>
/// Реєструє PostgreSQL-збереження окремих предметів одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IClothingItemRepository, ClothingItemPersistence>();
	}
}
