namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts.Persistence.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.AddScoped<CharacterDraftCache>();
		_ = services.AddScoped<ICharacterDraftRepository, CharacterDraftPersistence>();
		return services;
	}
}
