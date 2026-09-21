namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Change.Extensions;

/// <summary>
/// Реєструє use case зміни кількості предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddChange(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemQuantityChangeUseCase>();

		return services;
	}
}
