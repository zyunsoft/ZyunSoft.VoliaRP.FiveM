namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Outfits.Extensions;

/// <summary>Реєструє операції аутфітів.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOutfits(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<OutfitCreateOperation>();
	}
}
