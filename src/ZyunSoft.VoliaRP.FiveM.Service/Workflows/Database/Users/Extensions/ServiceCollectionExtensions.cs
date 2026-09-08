using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Resolve.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Extensions;

/// <summary>
/// Компонує workflow користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUsers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddResolve();
	}
}
