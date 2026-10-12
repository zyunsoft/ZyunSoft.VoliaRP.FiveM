using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Watch.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Watch.Extensions;

/// <summary>Реєструє модуль категорії годинник.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddWatch(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
