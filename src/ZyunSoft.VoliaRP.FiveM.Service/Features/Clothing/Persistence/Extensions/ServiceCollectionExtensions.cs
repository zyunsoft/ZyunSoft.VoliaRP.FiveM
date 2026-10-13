namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Persistence.Extensions;

/// <summary>Реєструє збереження предметів одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddClothingPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IClothingRepository, ClothingPersistence>();
	}
}
