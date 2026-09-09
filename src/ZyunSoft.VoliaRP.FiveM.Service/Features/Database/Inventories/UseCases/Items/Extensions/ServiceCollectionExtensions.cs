using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Move.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Split.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Extensions;

/// <summary>
/// Реєструє use case-и роботи з предметами інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddCreate()
			.AddQuantity()
			.AddMove()
			.AddSplit();
	}
}
