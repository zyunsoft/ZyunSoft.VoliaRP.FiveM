namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Split.Extensions;

/// <summary>
/// Реєструє use case розділення предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSplit(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventorySplitItemUseCase>();

		return services;
	}
}
