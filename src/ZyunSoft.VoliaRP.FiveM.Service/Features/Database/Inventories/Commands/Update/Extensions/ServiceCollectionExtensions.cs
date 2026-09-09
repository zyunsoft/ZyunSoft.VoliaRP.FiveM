namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update.Extensions;

/// <summary>
/// Реєструє команду оновлення предмета в інвентарі.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpdate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryUpdateCommand>();

		return services;
	}
}
