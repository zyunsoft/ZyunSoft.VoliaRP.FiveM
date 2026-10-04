using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Extensions;

/// <summary>
/// Реєструє модулі фічі users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddCharacters();
	}
}
