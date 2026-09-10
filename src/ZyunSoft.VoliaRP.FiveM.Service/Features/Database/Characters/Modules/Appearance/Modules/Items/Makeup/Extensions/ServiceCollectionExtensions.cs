using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMakeup(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemMakeupRepository, CharacterAppearanceItemMakeupPersistence>();

		return services;
	}
}
