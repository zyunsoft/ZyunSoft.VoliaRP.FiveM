using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.EnsureItemOwnership.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Extensions;

/// <summary>
/// Реєструє внутрішні команди фічі інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCommands(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddResolve()
			.AddUpdate()
			.AddEnsureItemOwnership();
	}
}
