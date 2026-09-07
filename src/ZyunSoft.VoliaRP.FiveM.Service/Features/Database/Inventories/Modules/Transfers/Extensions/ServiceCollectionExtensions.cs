namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfers.Extensions;

/// <summary>
/// Прокидає залежності модуля переміщень інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTransfers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services;
	}
}
