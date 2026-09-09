namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Resolve.Extensions;

/// <summary>
/// Реєструє команду отримання предмета для зміни.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolve(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemResolveCommand>();

		return services;
	}
}
