namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Create.Extensions;

/// <summary>Реєструє створення аутфітів.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<ClothingOutfitCreateOperation>();
	}
}
