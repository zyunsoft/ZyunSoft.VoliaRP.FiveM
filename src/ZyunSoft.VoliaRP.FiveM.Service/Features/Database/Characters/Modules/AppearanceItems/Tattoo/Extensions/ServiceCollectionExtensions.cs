using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTattoo(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemTattooRepository, CharacterAppearanceItemTattooPersistence>();

		return services;
	}
}
