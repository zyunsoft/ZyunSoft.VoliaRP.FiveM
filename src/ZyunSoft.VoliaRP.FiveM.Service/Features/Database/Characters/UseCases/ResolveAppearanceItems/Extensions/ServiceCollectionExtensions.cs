namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ResolveAppearanceItems.Extensions;

/// <summary>
/// Реєструє use case завантаження предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolveAppearanceItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemsResolveUseCase>();

		return services;
	}
}
