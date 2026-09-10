using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddHair(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemHairRepository, CharacterAppearanceItemHairPersistence>();

		return services;
	}
}
