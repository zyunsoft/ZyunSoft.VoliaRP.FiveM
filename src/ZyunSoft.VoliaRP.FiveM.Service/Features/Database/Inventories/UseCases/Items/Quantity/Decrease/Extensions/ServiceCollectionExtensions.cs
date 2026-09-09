namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Decrease.Extensions;

/// <summary>
/// Реєструє use case зменшення кількості предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDecrease(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryDecreaseItemQuantityUseCase>();

		return services;
	}
}
