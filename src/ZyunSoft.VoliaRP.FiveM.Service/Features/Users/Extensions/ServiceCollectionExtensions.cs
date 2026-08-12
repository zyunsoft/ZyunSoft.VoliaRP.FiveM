using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Extensions;

/// <summary>
/// Реєструє залежності фічі Users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUserDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddPersistenceDependencies();
	}
}
