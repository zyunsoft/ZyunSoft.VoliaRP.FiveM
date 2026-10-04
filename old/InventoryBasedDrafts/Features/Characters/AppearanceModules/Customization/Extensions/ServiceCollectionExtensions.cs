using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Extensions;

/// <summary>
/// Реєструє налаштування зовнішності персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCustomization(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddPersistence()
			.AddUseCases();
	}
}
