using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Presentation.Extensions;

/// <summary>
/// Реєструє presentation-залежності модуля очищення events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPresentation(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		TimeSpan cleanupInterval = configuration.GetRequiredTimeSpan(
			EventCleanupOptions.CleanupIntervalConfigurationKey);
		if (cleanupInterval <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{EventCleanupOptions.CleanupIntervalConfigurationKey}' має бути більшим за нуль.");
		}

		_ = services.AddOptions<EventCleanupOptions>()
			.Configure(options => options.CleanupInterval = cleanupInterval);

		return services.AddHostedService<EventCleanupBackgroundService>();
	}
}
