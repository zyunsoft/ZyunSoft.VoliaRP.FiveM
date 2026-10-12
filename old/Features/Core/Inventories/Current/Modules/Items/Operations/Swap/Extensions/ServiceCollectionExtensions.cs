namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Swap.Extensions;

/// <summary>
/// Реєструє операцію обміну предметів місцями.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSwap(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<InventoryItemSwapOperation>();
	}
}
