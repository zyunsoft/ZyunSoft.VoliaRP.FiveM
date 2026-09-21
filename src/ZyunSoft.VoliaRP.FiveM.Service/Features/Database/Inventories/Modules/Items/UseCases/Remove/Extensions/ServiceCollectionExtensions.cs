namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Remove.Extensions;

/// <summary>
/// Реєструє use case вилучення предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRemove(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemRemoveUseCase>();

		return services;
	}
}
