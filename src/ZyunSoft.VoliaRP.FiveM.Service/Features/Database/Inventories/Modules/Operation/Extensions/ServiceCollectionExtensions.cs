using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Extensions;

/// <summary>
/// Прокидає залежності модуля операцій над предметами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperation(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
