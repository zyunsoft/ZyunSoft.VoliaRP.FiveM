using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacterDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddPersistenceDependencies()
			.AddDraftDependencies();
	}
}
