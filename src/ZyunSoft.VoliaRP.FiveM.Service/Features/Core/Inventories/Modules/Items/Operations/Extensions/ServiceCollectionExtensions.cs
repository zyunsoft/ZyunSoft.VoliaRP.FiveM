using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Move.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Swap.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Extensions;

/// <summary>
/// Реєструє операції з предметами інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddCreate()
			.AddMove()
			.AddSwap();
	}
}
