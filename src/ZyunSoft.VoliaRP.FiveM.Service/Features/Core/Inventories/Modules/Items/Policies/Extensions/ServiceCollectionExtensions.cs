using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Extensions;

/// <summary>
/// Реєструє policies модуля предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPolicies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddOwnership();
	}
}
