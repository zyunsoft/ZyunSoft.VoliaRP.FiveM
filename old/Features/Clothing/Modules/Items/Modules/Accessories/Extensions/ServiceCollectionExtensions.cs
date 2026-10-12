using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Accessories.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Accessories.Extensions;

/// <summary>Реєструє модуль категорії аксесуари.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAccessories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
