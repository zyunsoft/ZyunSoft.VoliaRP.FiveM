using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.UpdateSetting.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі користувачів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddConnection()
			.AddUpdateSetting();
	}
}
