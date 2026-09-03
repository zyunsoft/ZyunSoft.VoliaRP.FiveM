using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Cleanup.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Extensions;

/// <summary>
/// Реєструє залежності фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності events до контейнера.
	/// </summary>
	internal static IServiceCollection AddEventsDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddPayloadRegistrationDependencies()
			.AddCleanupDependencies(configuration)
			.AddPersistenceDependencies(configuration);
	}
}
