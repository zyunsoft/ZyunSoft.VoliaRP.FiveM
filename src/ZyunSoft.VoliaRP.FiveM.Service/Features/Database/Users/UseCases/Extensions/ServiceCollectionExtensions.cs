using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Resolve.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Extensions;

/// <summary>
/// Компонує use case користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddResolve();
	}
}
