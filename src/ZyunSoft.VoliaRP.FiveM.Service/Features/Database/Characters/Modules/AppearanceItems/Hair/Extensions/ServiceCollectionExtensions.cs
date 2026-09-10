using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddHair(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemHairRepository, CharacterAppearanceItemHairPersistence>();

		return services;
	}
}
