using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries.Extensions;

/// <summary>
/// Прокидає залежності записів операцій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEntries(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
