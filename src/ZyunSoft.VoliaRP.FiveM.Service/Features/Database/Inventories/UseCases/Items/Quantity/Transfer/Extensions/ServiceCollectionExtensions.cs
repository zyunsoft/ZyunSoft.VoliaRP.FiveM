namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.Extensions;

/// <summary>
/// Реєструє use case перенесення кількості між предметами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTransfer(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryTransferItemQuantityUseCase>();

		return services;
	}
}
