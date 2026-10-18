namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCompleteCreation(this IServiceCollection services)
	{
		return services.AddScoped<CharacterCreationCompleteUseCase>()
			.AddScoped<Outfits.StarterOutfitGrantOperation>();
	}
}
