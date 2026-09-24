using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Items.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolvers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddInventory()
			.AddItems();
	}
}
