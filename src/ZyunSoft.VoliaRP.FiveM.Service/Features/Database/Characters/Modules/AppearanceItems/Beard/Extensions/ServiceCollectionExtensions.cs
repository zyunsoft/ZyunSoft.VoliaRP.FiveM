using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBeard(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemBeardRepository, CharacterAppearanceItemBeardPersistence>();

		return services;
	}
}
