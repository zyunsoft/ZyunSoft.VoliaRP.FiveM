using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Extensions;

/// <summary>
/// Компонує залежності application services.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddServices(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddDatabase();
	}
}
