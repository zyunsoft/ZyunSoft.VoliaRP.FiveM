using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Extensions;

/// <summary>
/// Реєструє залежності фічі users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUsersDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddUseCasesDependencies()
			.AddPersistenceDependencies();
	}
}
