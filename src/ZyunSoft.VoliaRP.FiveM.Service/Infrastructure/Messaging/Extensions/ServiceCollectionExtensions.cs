using Microsoft.Extensions.Configuration;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Messaging.RabbitMq.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Messaging.Extensions;

/// <summary>
/// Реєструє залежності обміну повідомленнями.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності брокерів повідомлень.
	/// </summary>
	public static IServiceCollection AddMessagingDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddRabbitMqDependencies(configuration);
	}
}
