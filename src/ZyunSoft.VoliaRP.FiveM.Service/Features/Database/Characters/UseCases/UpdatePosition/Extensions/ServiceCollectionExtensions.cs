namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.UpdatePosition.Extensions;

/// <summary>
/// Реєструє use case оновлення позиції персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpdatePosition(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterUpdatePositionUseCase>();
		return services;
	}
}
