namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.UpgradeType.Extensions;

/// <summary>Реєструє операцію підвищення типу рюкзака.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpgradeType(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<ClothingBackpackTypeUpgradeOperation>();
	}
}
