namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Add.Extensions;

/// <summary>
/// Реєструє use case додавання татуювань.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAdd(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemTattooAddUseCase>();

		return services;
	}
}
