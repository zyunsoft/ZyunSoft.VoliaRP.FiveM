using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Backpack.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Backpack.Extensions;

/// <summary>Реєструє модуль категорії рюкзак.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBackpack(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
