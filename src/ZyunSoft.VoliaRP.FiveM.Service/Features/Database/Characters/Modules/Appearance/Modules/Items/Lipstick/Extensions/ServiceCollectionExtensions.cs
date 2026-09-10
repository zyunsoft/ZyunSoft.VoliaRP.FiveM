using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddLipstick(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemLipstickRepository, CharacterAppearanceItemLipstickPersistence>();

		return services;
	}
}
