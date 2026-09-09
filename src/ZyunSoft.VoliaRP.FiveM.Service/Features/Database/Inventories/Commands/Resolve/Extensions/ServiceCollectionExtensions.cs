namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve.Extensions;

/// <summary>
/// Прокидає команду резолву інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolve(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryResolveCommand>();

		return services;
	}
}
