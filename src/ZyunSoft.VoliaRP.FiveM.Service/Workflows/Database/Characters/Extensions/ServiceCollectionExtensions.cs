using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Extensions;

/// <summary>
/// Компонує workflow персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacters(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddAppearance();
	}
}
