using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Extensions;

/// <summary>
/// Реєструє модулі фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddAppearanceItems();
	}
}
