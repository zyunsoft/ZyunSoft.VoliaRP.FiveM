using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.UseCases.Apply.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddHair(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddScoped<CharacterAppearanceItemHairRepository, CharacterAppearanceItemHairPersistence>()
			.AddScoped<CharacterAppearanceItemHairResolver>()
			.AddApplyHair();

		return services;
	}
}
