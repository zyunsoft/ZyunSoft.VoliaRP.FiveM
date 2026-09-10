using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBeard(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemBeardRepository, CharacterAppearanceItemBeardPersistence>();

		return services;
	}
}
