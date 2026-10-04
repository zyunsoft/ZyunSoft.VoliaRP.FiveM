using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Extensions;

/// <summary>Реєструє модуль категорії окуляри.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddGlasses(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
