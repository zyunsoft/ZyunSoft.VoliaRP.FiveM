namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership.Extensions;

/// <summary>
/// Реєструє policy перевірки власності предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOwnership(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemOwnershipValidator>();

		return services;
	}
}
