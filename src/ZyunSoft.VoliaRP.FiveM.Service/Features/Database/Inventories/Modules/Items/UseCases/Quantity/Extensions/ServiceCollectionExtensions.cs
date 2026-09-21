using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Change.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Transfer.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Extensions;

/// <summary>
/// Реєструє use case-и зміни кількості предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddQuantity(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddChange()
			.AddTransfer();
	}
}
