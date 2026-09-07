using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Extensions;

/// <summary>
/// Реєструє модуль поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCurrent(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
