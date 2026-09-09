namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Persistence.Extensions;

/// <summary>
/// Реєструє persistence персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<CharacterCache>();
		return services.AddScoped<CharacterRepository, CharacterPersistence>();
	}
}
