using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.AppendEntry.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Extensions;

/// <summary>
/// Реєструє команди історії операцій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperationHistory(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddAppendEntry()
			.AddSave();
	}
}
