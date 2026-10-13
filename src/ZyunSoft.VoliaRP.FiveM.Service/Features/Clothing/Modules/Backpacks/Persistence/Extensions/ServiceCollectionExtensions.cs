namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Persistence.Extensions;

/// <summary>Реєструє PostgreSQL-збереження рюкзаків.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IClothingBackpackRepository, ClothingBackpackPersistence>();
	}
}
