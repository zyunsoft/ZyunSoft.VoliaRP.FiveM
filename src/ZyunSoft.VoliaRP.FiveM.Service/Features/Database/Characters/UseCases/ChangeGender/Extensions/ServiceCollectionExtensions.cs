namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ChangeGender.Extensions;

/// <summary>
/// Реєструє use case зміни персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddChangeGender(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterChangeGenderUseCase>();
		return services;
	}
}
