using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Transfer.WithStacking.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Transfer.Extensions;

/// <summary>
/// Реєструє use case перенесення кількості між предметами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTransfer(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemQuantityTransferUseCase>();
		return services.AddWithStacking();
	}
}
