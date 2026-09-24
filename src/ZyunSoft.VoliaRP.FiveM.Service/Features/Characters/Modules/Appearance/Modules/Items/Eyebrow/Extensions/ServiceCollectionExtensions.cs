using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEyebrow(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemEyebrowRepository, CharacterAppearanceItemEyebrowPersistence>();

		return services;
	}
}
