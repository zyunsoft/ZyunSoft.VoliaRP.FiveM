using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers.Extensions;

/// <summary>
/// Прокидає залежності переміщень предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTransfers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
