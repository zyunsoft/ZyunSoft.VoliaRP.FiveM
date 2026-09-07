using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Extensions;

/// <summary>
/// Прокидає залежності модуля екземплярів предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInstance(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
