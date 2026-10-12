
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Persistence.Extensions;

/// <summary>
/// Реєструє PostgreSQL-збереження записів каталогу одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IClothingCatalogRepository, ClothingCatalogPersistence>();
	}
}
