namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSaveAppearance(this IServiceCollection services)
	{
		return services.AddScoped<CharacterAppearanceSaveUseCase>();
	}
}
