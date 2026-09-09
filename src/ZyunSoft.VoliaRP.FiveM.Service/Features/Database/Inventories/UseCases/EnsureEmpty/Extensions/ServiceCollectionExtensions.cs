namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.EnsureEmpty.Extensions;

/// <summary>
/// Реєструє use case перевірки порожнього інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEnsureEmpty(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryEnsureEmptyUseCase>();

		return services;
	}
}
