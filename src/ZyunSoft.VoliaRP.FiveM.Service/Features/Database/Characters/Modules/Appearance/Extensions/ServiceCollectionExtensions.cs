using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Extensions;

/// <summary>
/// Реєструє appearance-предмети персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAppearance(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddModules();
	}
}
