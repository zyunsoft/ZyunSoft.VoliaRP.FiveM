namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Items.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterAppearanceItemsResolver>();
	}
}
