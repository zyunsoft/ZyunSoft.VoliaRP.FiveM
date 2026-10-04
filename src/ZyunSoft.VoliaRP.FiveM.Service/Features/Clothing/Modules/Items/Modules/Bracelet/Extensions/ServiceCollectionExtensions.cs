using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Bracelet.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Bracelet.Extensions;

/// <summary>Реєструє модуль категорії браслет.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBracelet(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
