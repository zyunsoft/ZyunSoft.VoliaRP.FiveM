namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Create.Extensions;

/// <summary>Реєструє операцію створення предмета одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<ClothingCreateOperation>();
	}
}
