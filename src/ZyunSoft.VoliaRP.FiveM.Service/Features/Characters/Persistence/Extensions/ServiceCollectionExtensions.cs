namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.AddScoped<CharacterCache>();
		_ = services.AddScoped<CharacterOwnerCache>();
		_ = services.AddScoped<ICharacterRepository, CharacterPersistence>();
		return services;
	}
}
