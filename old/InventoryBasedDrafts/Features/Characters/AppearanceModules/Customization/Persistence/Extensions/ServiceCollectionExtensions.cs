namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Persistence.Extensions;

/// <summary>
/// Реєструє PostgreSQL-збереження налаштувань зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<ICharacterAppearanceCustomizationRepository, CharacterAppearanceCustomizationPersistence>();
	}
}
