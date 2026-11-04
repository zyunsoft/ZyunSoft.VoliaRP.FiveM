using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup.Extensions;

/// <summary>
/// Реєструє сценарій очищення застарілих подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCleanup(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddScoped<DamageHistoryCleanupUseCase>()
			.AddPresentation(configuration);
	}
}
