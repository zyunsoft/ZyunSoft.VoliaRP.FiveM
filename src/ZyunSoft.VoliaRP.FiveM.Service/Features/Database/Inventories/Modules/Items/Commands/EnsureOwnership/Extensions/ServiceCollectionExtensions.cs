namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership.Extensions;

/// <summary>
/// Реєструє команду перевірки належності предмета власнику.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEnsureOwnership(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemEnsureOwnershipCommand>();

		return services;
	}
}
