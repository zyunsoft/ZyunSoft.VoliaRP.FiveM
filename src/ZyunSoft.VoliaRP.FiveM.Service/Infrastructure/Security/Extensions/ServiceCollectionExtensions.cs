using DataProtectionServiceCollectionExtensions = ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.DataProtection.Extensions.ServiceCollectionExtensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.Extensions;

/// <summary>
/// Реєструє залежності безпеки.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності Data Protection.
	/// </summary>
	public static IServiceCollection AddSecurity(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return DataProtectionServiceCollectionExtensions.AddDataProtection(services);
	}
}
