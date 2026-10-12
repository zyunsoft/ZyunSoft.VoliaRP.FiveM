using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Extensions;

/// <summary>
/// Реєструє модулі фічі одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddItems()
			.AddOutfits();
	}
}
