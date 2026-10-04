namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Persistence.Extensions;

/// <summary>
/// Реєструє PostgreSQL-збереження предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<ICharacterAppearanceItemRepository, CharacterAppearanceItemPersistence>();
	}
}
