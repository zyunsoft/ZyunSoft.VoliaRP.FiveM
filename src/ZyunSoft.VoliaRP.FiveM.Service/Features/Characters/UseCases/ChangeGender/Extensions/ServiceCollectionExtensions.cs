namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddChangeGender(this IServiceCollection services)
	{
		return services.AddScoped<CharacterGenderChangeUseCase>();
	}
}
