using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation.Cleanup.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation.Extensions;

/// <summary>
/// Компонує presentation-залежності фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPresentation(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddCleanup(configuration);
	}
}
