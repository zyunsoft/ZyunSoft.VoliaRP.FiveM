namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Persistence.Extensions;

/// <summary>
/// Реєструє збереження каталогу зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped(
			typeof(ICharacterAppearanceCatalogRepository<>),
			typeof(CharacterAppearanceCatalogPersistence<>));
	}
}
