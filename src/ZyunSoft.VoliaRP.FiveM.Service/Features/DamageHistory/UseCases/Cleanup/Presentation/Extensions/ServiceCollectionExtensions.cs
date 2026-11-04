namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup.Presentation.Extensions;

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

		_ = services.AddOptions<DamageHistoryCleanupOptions>()
			.Bind(configuration.GetSection(DamageHistoryCleanupOptions.SectionName))
			.Validate(
				options => options.CleanupInterval > TimeSpan.Zero,
				$"Значення налаштування '{DamageHistoryCleanupOptions.CleanupIntervalConfigurationKey}' має бути більшим за нуль.")
			.ValidateOnStart();

		return services.AddHostedService<DamageHistoryCleanupBackgroundService>();
	}
}
