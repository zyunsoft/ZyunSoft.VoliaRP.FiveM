using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Extensions;

/// <summary>
/// Реєструє cleanup-залежності фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCleanup(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		TimeSpan retention = configuration.GetRequiredTimeSpan(EventCleanupOptions.RetentionConfigurationKey);
		if (retention <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{EventCleanupOptions.RetentionConfigurationKey}' має бути більшим за нуль.");
		}

		TimeSpan cleanupInterval = configuration.GetRequiredTimeSpan(EventCleanupOptions.CleanupIntervalConfigurationKey);
		if (cleanupInterval <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{EventCleanupOptions.CleanupIntervalConfigurationKey}' має бути більшим за нуль.");
		}

		_ = services.AddOptions<EventCleanupOptions>()
			.Configure(options =>
			{
				options.Retention = retention;
				options.CleanupInterval = cleanupInterval;
			});
		_ = services.AddHostedService<EventCleanupService>();

		return services;
	}
}
