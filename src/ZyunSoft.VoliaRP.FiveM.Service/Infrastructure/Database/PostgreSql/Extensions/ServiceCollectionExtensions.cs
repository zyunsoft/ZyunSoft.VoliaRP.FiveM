using Microsoft.Extensions.Diagnostics.HealthChecks;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql.Extensions;

/// <summary>
/// Реєструє залежності PostgreSQL.
/// </summary>
internal static class ServiceCollectionExtensions
{
	private const string ConnectionStringName = "Postgres";
	private const string HealthCheckName = "postgres";
	private static readonly string[] HealthCheckTags = ["ready"];
	private static readonly TimeSpan HealthCheckTimeout = TimeSpan.FromSeconds(5);

	/// <summary>
	/// Додає пул підключень PostgreSQL і readiness health check.
	/// </summary>
	public static IServiceCollection AddPostgreSql(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		var connectionString = configuration.GetConnectionString(ConnectionStringName)
			?? throw new InvalidOperationException($"Рядок підключення '{ConnectionStringName}' не знайдено.");

		_ = services.AddSingleton(_ => NpgsqlDataSource.Create(connectionString));
		_ = services.AddSingleton<PostgreSqlTransaction>();
		_ = services.AddSingleton<IUnitOfWork>(serviceProvider =>
			serviceProvider.GetRequiredService<PostgreSqlTransaction>());
		_ = services.AddHealthChecks().AddNpgSql(
			connectionString: connectionString,
			name: HealthCheckName,
			failureStatus: HealthStatus.Unhealthy,
			tags: HealthCheckTags,
			timeout: HealthCheckTimeout);

		return services;
	}
}
