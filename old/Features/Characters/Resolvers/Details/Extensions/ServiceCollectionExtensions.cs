namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Details.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacterDetails(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddScoped<CharacterDetailsResolver>();
	}
}
