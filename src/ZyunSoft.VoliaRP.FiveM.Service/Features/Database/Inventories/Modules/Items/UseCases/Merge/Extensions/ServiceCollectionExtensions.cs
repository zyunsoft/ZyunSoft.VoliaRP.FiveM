namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Merge.Extensions;

/// <summary>
/// Реєструє use case об'єднання предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMerge(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryItemMergeUseCase>();

		return services;
	}
}
