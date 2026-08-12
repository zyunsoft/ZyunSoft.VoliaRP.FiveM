using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Persistence.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі service events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає persistence-залежності service events до контейнера.
	/// </summary>
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddSingleton<ServiceEventSerializer>();
		_ = services.AddScoped<IServiceEventRepository, ServiceEventPersistence>();
		_ = services.AddScoped<ServiceEventPublisher>();

		return services;
	}
}
