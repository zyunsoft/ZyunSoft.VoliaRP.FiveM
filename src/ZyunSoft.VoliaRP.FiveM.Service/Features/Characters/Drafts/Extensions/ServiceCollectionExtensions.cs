using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDraftDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddPersistenceDependencies();
	}
}
