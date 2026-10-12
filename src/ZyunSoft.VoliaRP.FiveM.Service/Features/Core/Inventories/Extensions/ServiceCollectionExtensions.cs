namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

/// <summary>
/// Реєструє залежності фічі інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services;
	}
}
