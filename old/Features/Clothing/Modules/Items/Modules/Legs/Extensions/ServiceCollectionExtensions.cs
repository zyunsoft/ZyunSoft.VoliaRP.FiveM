using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Legs.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Legs.Extensions;

/// <summary>Реєструє модуль категорії штани.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddLegs(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
