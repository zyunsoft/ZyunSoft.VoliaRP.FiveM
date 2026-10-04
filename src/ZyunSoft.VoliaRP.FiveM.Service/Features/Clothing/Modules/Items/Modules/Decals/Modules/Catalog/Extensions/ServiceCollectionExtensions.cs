using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Decals.Modules.Catalog.Extensions;

/// <summary>Реєструє тип каталогу категорії накладні елементи одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCatalog(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddSingleton<ClothingCatalogType>(ClothingDecalsCatalogType.Instance);
	}
}
