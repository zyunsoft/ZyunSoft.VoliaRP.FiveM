using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard.UseCases.Apply.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBeard(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddScoped<CharacterAppearanceItemBeardRepository, CharacterAppearanceItemBeardPersistence>()
			.AddScoped<CharacterAppearanceItemBeardResolver>()
			.AddApplyBeard();

		return services;
	}
}
