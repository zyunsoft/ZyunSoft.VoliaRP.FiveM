using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Extensions;

/// <summary>
/// Реєструє окремі предмети одягу та їхні каталоги.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddModules()
			.AddCatalogs()
			.AddOperations()
			.AddPersistence();
	}
}
