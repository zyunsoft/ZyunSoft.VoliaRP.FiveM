namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.EnsureItemOwnership.Extensions;

/// <summary>
/// Реєструє команду перевірки належності предмета власнику.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEnsureItemOwnership(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryEnsureItemOwnershipCommand>();

		return services;
	}
}
