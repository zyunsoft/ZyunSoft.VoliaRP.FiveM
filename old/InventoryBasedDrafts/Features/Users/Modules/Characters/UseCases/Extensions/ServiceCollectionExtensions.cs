using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.UseCases.Create.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.UseCases.Extensions;

/// <summary>
/// Реєструє сценарії інвентаря персонажів користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddCreate();
	}
}
