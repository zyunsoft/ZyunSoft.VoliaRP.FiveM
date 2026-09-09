namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.AppendEntry.Extensions;

/// <summary>
/// Реєструє команду додавання записів до історії операцій інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAppendEntry(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryAppendOperationEntryHistoryCommand>();

		return services;
	}
}
