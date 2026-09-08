using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Extensions;

/// <summary>
/// Прокидає залежності модуля очищення events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCleanup(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddPresentation(configuration);
	}
}
