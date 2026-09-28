namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Cleanup.Presentation.Extensions;

/// <summary>
/// Реєструє фонове очищення застарілих подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPresentation(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<EventCleanupOptions>()
			.Bind(configuration.GetSection(EventCleanupOptions.SectionName))
			.Validate(
				options => options.CleanupInterval > TimeSpan.Zero,
				$"Значення налаштування '{EventCleanupOptions.CleanupIntervalConfigurationKey}' має бути більшим за нуль.")
			.ValidateOnStart();

		return services.AddHostedService<EventCleanupBackgroundService>();
	}
}
