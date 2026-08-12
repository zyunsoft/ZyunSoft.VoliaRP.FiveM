using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Cleanup.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Extensions;

/// <summary>
/// Реєструє залежності фічі service events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності service events до контейнера.
	/// </summary>
	internal static IServiceCollection AddServiceEventDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddPayloadRegistrationDependencies()
			.AddCleanupDependencies(configuration)
			.AddPersistenceDependencies(configuration);
	}
}
