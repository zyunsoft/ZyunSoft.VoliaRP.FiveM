using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Resolve.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Extensions;

/// <summary>
/// Реєструє команди модуля предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCommands(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddResolve()
			.AddEnsureOwnership();
	}
}
