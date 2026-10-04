using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Extensions;

/// <summary>
/// Реєструє модулі фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddInventories().AddAppearance();
	}
}
