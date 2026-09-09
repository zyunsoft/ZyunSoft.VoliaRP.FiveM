using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Decrease.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Increase.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Extensions;

/// <summary>
/// Реєструє use case-и зміни кількості предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddQuantity(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddDecrease()
			.AddIncrease()
			.AddTransfer();
	}
}
