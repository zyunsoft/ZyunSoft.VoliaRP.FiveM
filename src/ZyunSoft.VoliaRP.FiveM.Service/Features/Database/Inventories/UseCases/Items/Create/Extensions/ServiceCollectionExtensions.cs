namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create.Extensions;

/// <summary>
/// Реєструє use case створення предмета інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryCreateItemUseCase>();

		return services;
	}
}
