namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності операцій над предметами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<ItemOperationRepository, ItemOperationPersistence>();

		return services;
	}
}
