using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Diagnostics.HealthChecks;

using RabbitMQ.Client;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Messaging.RabbitMq.Extensions;

/// <summary>
/// Реєструє залежності RabbitMQ.
/// </summary>
internal static class ServiceCollectionExtensions
{
	private const string ConnectionStringName = "RabbitMQ";
	private const string HealthCheckName = "rabbitmq";
	private static readonly string[] HealthCheckTags = ["ready"];
	private static readonly TimeSpan HealthCheckTimeout = TimeSpan.FromSeconds(5);

	/// <summary>
	/// Додає підключення до RabbitMQ та readiness health check.
	/// </summary>
	public static IServiceCollection AddRabbitMqDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		var connectionString = configuration.GetConnectionString(ConnectionStringName)
			?? throw new InvalidOperationException($"Рядок підключення '{ConnectionStringName}' не знайдено.");

		_ = services.AddSingleton<IConnection>(_ =>
		{
			ConnectionFactory factory = new() { Uri = new(connectionString) };
			return factory.CreateConnectionAsync().GetAwaiter().GetResult();
		});

		_ = services.AddHealthChecks().AddRabbitMQ(
			factory: serviceProvider => serviceProvider.GetRequiredService<IConnection>(),
			name: HealthCheckName,
			failureStatus: HealthStatus.Unhealthy,
			tags: HealthCheckTags,
			timeout: HealthCheckTimeout);

		return services;
	}
}
