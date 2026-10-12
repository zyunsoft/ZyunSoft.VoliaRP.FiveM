namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Garment.Extensions;

/// <summary>
/// Реєструє операцію додавання окремого предмета одягу до outfit.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddGarment(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<OutfitGarmentAddOperation>();
	}
}
