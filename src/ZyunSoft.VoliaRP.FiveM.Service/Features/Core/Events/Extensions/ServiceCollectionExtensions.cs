using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Extensions;

/// <summary>
/// Реєструє залежності фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності events до контейнера.
	/// </summary>
	internal static IServiceCollection AddEvents(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddScoped<EventPublisher>()
			.AddPayload()
			.AddPersistence(configuration)
			.AddUseCases(configuration);
	}
}
