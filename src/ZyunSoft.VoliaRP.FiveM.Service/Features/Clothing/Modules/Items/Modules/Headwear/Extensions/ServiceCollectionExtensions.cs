using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Headwear.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Headwear.Extensions;

/// <summary>Реєструє модуль категорії головний убір.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddHeadwear(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
