namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Character.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacter(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterResolver>();
	}
}
