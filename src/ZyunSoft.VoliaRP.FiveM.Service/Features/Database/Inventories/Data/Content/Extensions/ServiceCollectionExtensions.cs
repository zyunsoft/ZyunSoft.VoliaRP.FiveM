using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Extensions;

/// <summary>
/// Прокидає залежності даних вмісту інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddContent(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
