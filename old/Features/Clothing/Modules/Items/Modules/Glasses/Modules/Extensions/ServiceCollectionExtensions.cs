using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Modules.Catalog.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Modules.Extensions;

/// <summary>Реєструє підмодулі каталогу типу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddCatalog();
	}
}
