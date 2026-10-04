using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Lipstick.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Lipstick.UseCases.Apply.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Lipstick.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddLipstick(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddScoped<CharacterAppearanceItemLipstickRepository, CharacterAppearanceItemLipstickPersistence>()
			.AddScoped<CharacterAppearanceItemLipstickResolver>()
			.AddApplyLipstick();

		return services;
	}
}
