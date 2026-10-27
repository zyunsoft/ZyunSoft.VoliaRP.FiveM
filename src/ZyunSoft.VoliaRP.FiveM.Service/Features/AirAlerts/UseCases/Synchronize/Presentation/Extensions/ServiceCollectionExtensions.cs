namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize.Presentation.Extensions;

/// <summary>Реєструє періодичний запуск синхронізації.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPresentation(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<AirAlertSynchronizationOptions>()
			.Bind(configuration.GetSection(AirAlertSynchronizationOptions.SectionName))
			.Validate(
				static options => options.Interval >= TimeSpan.FromSeconds(4)
					&& options.Interval <= TimeSpan.FromHours(1),
				$"'{AirAlertSynchronizationOptions.SectionName}:Interval' має бути від 4 секунд до 1 години.")
			.ValidateOnStart();

		return services.AddHostedService<AirAlertSynchronizationBackgroundService>();
	}
}
