using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Decals.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Decals.Extensions;

/// <summary>Реєструє модуль категорії накладні елементи одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDecals(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
