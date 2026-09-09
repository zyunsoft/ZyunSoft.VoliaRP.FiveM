namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Increase.Extensions;

/// <summary>
/// Реєструє use case збільшення кількості предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddIncrease(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryIncreaseItemQuantityUseCase>();

		return services;
	}
}
