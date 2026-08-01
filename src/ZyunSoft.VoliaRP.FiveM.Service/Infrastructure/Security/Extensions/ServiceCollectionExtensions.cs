using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.DataProtection.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.Extensions;

/// <summary>
/// Реєструє залежності безпеки.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності Data Protection.
	/// </summary>
	public static IServiceCollection AddSecurityDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddDataProtectionDependencies();
	}
}
