using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.Extensions;

/// <summary>
/// Реєструє команди модуля операцій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCommands(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddOperationHistory();
	}
}
