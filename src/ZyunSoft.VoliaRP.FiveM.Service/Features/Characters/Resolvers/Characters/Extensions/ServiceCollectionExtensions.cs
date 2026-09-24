namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Characters.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacters(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharactersResolver>();
	}
}
