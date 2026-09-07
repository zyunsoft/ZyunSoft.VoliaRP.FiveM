using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Extensions;

/// <summary>
/// Прокидає залежності модуля визначень предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDefinition(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
