using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Extensions;

/// <summary>
/// Реєструє модулі ядра інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddItems();
	}
}
