using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Extensions;

/// <summary>
/// Реєструє підмодулі appearance.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddItems();
	}
}
