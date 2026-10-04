namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Create.Extensions;

/// <summary>
/// Реєструє операцію створення outfit-предмета.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<OutfitCreateOperation>();
	}
}
