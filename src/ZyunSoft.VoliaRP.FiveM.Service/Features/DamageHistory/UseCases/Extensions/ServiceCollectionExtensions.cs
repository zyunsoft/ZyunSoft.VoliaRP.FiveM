using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Search.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services, IConfiguration configuration)
	{
		return services.AddSearch().AddSynchronization().AddCleanup(configuration);
	}
}
