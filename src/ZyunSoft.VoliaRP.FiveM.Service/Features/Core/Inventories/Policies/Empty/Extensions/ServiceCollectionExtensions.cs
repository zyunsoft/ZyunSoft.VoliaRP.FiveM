namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Policies.Empty.Extensions;

/// <summary>
/// Реєструє політики порожнього інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEmpty(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryEmptyValidator>();

		return services;
	}
}
