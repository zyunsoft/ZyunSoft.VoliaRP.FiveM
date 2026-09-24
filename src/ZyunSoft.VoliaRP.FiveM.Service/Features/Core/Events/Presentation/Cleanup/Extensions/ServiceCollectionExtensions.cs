using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation.Cleanup.Extensions;

/// <summary>
/// Реєструє presentation-залежності очищення events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCleanup(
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
