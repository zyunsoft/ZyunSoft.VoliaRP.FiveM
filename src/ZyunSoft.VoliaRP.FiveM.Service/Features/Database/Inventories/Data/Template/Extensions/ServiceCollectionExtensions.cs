using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Extensions;

/// <summary>
/// Прокидає залежності шаблону інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTemplate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
