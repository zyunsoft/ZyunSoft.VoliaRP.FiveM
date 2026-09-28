using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Details.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolvers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddCharacterDetails();
	}
}
