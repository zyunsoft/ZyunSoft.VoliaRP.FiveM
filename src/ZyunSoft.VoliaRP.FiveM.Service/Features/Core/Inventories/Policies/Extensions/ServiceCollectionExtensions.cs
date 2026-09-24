using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Policies.Empty.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Policies.Extensions;

/// <summary>
/// Реєструє політики фічі інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPolicies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddEmpty();
	}
}
