using Microsoft.Extensions.Configuration;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.Extensions;

/// <summary>
/// Реєструє залежності бази даних.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає PostgreSQL і пов'язані залежності бази даних.
	/// </summary>
	public static IServiceCollection AddDatabaseDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddPostgreSqlDependencies(configuration);
	}
}
