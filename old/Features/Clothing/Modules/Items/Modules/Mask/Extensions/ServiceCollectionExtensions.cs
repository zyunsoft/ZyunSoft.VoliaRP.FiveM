using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Mask.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Mask.Extensions;

/// <summary>Реєструє модуль категорії маска.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMask(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
