namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence.Extensions;

/// <summary>Реєструє збереження предметів одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<IClothingItemRepository, ClothingItemPersistence>();
	}
}
