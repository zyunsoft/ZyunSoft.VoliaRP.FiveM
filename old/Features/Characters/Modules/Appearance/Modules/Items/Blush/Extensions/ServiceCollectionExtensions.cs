using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush.UseCases.Apply.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBlush(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddScoped<CharacterAppearanceItemBlushRepository, CharacterAppearanceItemBlushPersistence>()
			.AddScoped<CharacterAppearanceItemBlushResolver>()
			.AddApplyBlush();

		return services;
	}
}
