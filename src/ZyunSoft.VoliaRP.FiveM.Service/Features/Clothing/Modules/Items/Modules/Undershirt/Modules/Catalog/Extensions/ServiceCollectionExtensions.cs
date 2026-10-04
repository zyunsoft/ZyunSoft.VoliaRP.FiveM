using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Undershirt.Modules.Catalog.Extensions;

/// <summary>Реєструє тип каталогу категорії нижній шар одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCatalog(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddSingleton<ClothingCatalogType>(ClothingUndershirtCatalogType.Instance);
	}
}
