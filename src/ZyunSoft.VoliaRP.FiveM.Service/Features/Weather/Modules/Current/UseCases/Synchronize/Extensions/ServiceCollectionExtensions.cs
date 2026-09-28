namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize.Extensions;

/// <summary>
/// Реєструє use case синхронізації поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronize(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<WeatherCurrentSynchronizeUseCase>();
	}
}
