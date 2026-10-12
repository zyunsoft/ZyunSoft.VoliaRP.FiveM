namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Operations.Create.Extensions;

/// <summary>Реєструє операцію створення інвентаря.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<InventoryCreateOperation>();
	}
}
