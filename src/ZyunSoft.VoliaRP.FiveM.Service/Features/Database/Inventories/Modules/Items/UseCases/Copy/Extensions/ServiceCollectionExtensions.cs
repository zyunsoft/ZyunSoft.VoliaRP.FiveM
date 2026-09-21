namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Copy.Extensions;

/// <summary>
/// Реєструє use case копіювання предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCopy(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemCopyUseCase>();
		_ = services.AddScoped<InventoryItemCopyWithStackingUseCase>();
		return services;
	}
}
