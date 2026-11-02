namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ReopenCreation.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddReopenCreation(this IServiceCollection services)
	{
		return services.AddScoped<CharacterCreationReopenUseCase>();
	}
}
