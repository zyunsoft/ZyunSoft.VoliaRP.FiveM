using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.DataProtection.KeyManagement;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.DataProtection.Extensions;

/// <summary>
/// Реєструє залежності ASP.NET Core Data Protection.
/// </summary>
internal static class ServiceCollectionExtensions
{
	private const string ApplicationName = "ZyunSoft.VoliaRP.FiveM";

	/// <summary>
	/// Додає PostgreSQL-сховище ключів Data Protection.
	/// </summary>
	public static IServiceCollection AddDataProtection(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<PostgreSqlXmlRepository>();
		_ = DataProtectionServiceCollectionExtensions
			.AddDataProtection(services)
			.SetApplicationName(ApplicationName);
		_ = services.AddOptions<KeyManagementOptions>()
			.Configure<PostgreSqlXmlRepository>(static (options, repository) => options.XmlRepository = repository);

		return services;
	}
}
