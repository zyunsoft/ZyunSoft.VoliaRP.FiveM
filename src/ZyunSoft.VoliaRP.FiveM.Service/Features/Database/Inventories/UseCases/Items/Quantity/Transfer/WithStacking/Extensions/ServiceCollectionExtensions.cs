namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.WithStacking.Extensions;

/// <summary>
/// Реєструє перенесення кількості з пріоритетним об'єднанням у стос.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddWithStacking(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemQuantityTransferWithStackingUseCase>();
		return services;
	}
}
