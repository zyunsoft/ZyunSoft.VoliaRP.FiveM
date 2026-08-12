using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Cleanup.Extensions;

/// <summary>
/// Реєструє cleanup-залежності фічі service events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCleanupDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		TimeSpan retention = configuration.GetRequiredTimeSpan(ServiceEventCleanupOptions.RetentionConfigurationKey);
		if (retention <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{ServiceEventCleanupOptions.RetentionConfigurationKey}' має бути більшим за нуль.");
		}

		TimeSpan cleanupInterval = configuration.GetRequiredTimeSpan(ServiceEventCleanupOptions.CleanupIntervalConfigurationKey);
		if (cleanupInterval <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{ServiceEventCleanupOptions.CleanupIntervalConfigurationKey}' має бути більшим за нуль.");
		}

		_ = services.AddOptions<ServiceEventCleanupOptions>()
			.Configure(options =>
			{
				options.Retention = retention;
				options.CleanupInterval = cleanupInterval;
			});
		_ = services.AddHostedService<ServiceEventCleanupService>();

		return services;
	}
}
