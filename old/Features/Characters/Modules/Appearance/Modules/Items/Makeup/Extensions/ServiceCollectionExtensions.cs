using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup.UseCases.Apply.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMakeup(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddScoped<CharacterAppearanceItemMakeupRepository, CharacterAppearanceItemMakeupPersistence>()
			.AddScoped<CharacterAppearanceItemMakeupResolver>()
			.AddApplyMakeup();

		return services;
	}
}
