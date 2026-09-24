using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition.Extensions;

/// <summary>
/// Прокидає залежності визначень предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDefinition(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
