using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Extensions;

/// <summary>
/// Реєструє залежності фічі users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUsers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddPersistence()
			.AddUseCases();
	}
}
