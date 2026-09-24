namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventory(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterAppearanceInventoryResolver>();
	}
}
