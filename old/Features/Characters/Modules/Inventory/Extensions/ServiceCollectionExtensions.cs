namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventory.Extensions;

/// <summary>
/// Реєструє модуль інвентаря персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventory(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services;
	}
}
