namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence.Extensions;

/// <summary>
/// Реєструє збереження даних персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddSingleton<CharacterCache>()
			.AddScoped<ICharacterRepository, CharacterPersistence>();
	}
}
