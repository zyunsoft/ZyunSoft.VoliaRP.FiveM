using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Search.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		return services.AddSearch().AddSynchronization();
	}
}
