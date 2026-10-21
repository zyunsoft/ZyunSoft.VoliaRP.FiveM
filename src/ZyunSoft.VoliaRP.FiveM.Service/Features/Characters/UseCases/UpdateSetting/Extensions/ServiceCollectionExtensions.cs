namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdateSetting.Extensions;

/// <summary>
/// Реєструє залежності оновлення налаштувань персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpdateSetting(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<UpdateSettingUseCase>();
	}
}
