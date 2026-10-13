namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence.Extensions;

/// <summary>Реєструє збереження аутфітів.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IClothingOutfitRepository, ClothingOutfitPersistence>();
	}
}
