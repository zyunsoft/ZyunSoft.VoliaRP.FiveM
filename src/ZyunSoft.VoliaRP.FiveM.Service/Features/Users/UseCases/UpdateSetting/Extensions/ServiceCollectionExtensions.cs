namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.UpdateSetting.Extensions;

/// <summary>
/// Реєструє залежності оновлення параметра налаштування.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpdateSetting(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<UpdateSettingUseCase>();
	}
}
