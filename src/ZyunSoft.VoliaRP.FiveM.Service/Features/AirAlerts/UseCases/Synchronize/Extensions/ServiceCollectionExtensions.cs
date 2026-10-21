namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize.Extensions;

/// <summary>Реєструє сценарій синхронізації повітряних тривог.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronize(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<AirAlertSynchronizeUseCase>();
	}
}
