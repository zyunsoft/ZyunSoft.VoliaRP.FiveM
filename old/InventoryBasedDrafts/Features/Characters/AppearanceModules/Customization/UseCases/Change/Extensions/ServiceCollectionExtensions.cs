namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.UseCases.Change.Extensions;

/// <summary>
/// Реєструє зміну налаштувань зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddChange(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterAppearanceCustomizationChangeUseCase>();
	}
}
