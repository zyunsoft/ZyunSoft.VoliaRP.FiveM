using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Extensions;

/// <summary>
/// Прокидає залежності модулів events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCleanup(configuration)
			.AddPayloadRegistration();
	}
}
