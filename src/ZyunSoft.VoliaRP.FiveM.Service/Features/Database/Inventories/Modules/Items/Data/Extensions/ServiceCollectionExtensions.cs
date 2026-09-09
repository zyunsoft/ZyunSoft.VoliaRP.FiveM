using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Extensions;

/// <summary>
/// Прокидає залежності даних модуля предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddData(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddDefinition();
	}
}
