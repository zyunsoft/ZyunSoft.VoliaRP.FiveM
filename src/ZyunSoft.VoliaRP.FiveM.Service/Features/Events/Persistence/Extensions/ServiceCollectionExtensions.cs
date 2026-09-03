using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає persistence-залежності events до контейнера.
	/// </summary>
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddSingleton<EventSerializer>();
		_ = services.AddScoped<IEventRepository, EventPersistence>();
		_ = services.AddScoped<EventPublisher>();

		return services;
	}
}
