using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Extensions;

/// <summary>
/// Прокидає залежності модулів предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddDefinition()
			.AddInstance();
	}
}
