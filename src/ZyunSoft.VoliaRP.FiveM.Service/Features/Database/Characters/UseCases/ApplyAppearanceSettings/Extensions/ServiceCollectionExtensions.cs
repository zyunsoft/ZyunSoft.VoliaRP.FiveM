namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings.Extensions;

/// <summary>
/// Реєструє use case застосування налаштувань зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApplyAppearanceSettings(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterApplyAppearanceSettingsUseCase>();
		return services;
	}
}
