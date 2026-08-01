using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Diagnostics.HealthChecks;

using StackExchange.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis.Extensions;

/// <summary>
/// Реєструє залежності Redis.
/// </summary>
internal static class ServiceCollectionExtensions
{
	private const string ConnectionStringName = "Redis";
	private const string HealthCheckName = "redis";
	private static readonly string[] HealthCheckTags = ["ready"];
	private static readonly TimeSpan HealthCheckTimeout = TimeSpan.FromSeconds(5);

	/// <summary>
	/// Додає підключення Redis і readiness health check.
	/// </summary>
	public static IServiceCollection AddRedisDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		var connectionString = configuration.GetConnectionString(ConnectionStringName)
			?? throw new InvalidOperationException($"Рядок підключення '{ConnectionStringName}' не знайдено.");

		_ = services.AddSingleton<IConnectionMultiplexer>(_ => ConnectionMultiplexer.Connect(connectionString));
		_ = services.AddHealthChecks().AddRedis(
			connectionMultiplexerFactory: serviceProvider => serviceProvider.GetRequiredService<IConnectionMultiplexer>(),
			name: HealthCheckName,
			failureStatus: HealthStatus.Unhealthy,
			tags: HealthCheckTags,
			timeout: HealthCheckTimeout);

		return services;
	}
}
