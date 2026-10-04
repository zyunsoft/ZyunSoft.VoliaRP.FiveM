namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Move.Extensions;

/// <summary>
/// Реєструє операцію переміщення предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMove(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<InventoryItemMoveOperation>();
	}
}
