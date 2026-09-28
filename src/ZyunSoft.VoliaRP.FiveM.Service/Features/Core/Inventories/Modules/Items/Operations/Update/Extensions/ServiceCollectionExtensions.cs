namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update.Extensions;

/// <summary>
/// Реєструє use case оновлення предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpdate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemUpdateOperation>();
		return services;
	}
}
