using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBlush(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemBlushRepository, CharacterAppearanceItemBlushPersistence>();

		return services;
	}
}
