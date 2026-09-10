using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTattoo(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemTattooRepository, CharacterAppearanceItemTattooPersistence>();

		return services;
	}
}
