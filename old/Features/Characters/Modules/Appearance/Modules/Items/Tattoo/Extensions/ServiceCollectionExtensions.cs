using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTattoo(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddScoped<CharacterAppearanceItemTattooRepository, CharacterAppearanceItemTattooPersistence>()
			.AddScoped<CharacterAppearanceItemTattooListResolver>()
			.AddUseCases();

		return services;
	}
}
