using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDamageHistory(this IServiceCollection services, IConfiguration configuration)
	{
		return services.AddPersistence().AddUseCases(configuration);
	}
}
