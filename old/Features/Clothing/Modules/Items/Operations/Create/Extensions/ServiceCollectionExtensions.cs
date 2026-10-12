namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Create.Extensions;

/// <summary>
/// Реєструє створення окремих предметів одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<ClothingItemCreateOperation>();
	}
}
