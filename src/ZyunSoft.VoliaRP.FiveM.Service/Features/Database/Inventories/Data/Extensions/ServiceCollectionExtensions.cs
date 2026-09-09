using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Extensions;

/// <summary>
/// Прокидає залежності даних інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddData(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddContent()
			.AddTemplate();
	}
}
