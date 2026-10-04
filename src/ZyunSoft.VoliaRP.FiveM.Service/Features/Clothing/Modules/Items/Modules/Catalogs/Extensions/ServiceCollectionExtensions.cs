using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Persistence.Extensions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Extensions;

/// <summary>
/// Реєструє спільне збереження каталогів одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCatalogs(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.AddSingleton<ClothingCatalogTypeRegistry>();
		return services.AddPersistence();
	}
}
