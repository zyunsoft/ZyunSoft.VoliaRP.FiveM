using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Undershirt.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Undershirt.Extensions;

/// <summary>Реєструє модуль категорії нижній шар одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUndershirt(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
