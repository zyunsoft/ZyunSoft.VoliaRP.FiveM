using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.EnsureEmpty.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddEnsureEmpty()
			.AddItems();
	}
}
