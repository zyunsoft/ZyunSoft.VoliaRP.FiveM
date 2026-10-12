using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Footwear.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Footwear.Extensions;

/// <summary>Реєструє модуль категорії взуття.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddFootwear(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
