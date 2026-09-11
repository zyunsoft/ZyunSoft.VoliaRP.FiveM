namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Change.Extensions;

/// <summary>
/// Реєструє use case зміни персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddChange(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterChangeUseCase>();
		return services;
	}
}
