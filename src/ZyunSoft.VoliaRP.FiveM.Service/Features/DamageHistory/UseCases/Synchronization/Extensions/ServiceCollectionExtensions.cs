using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronization(this IServiceCollection services)
	{
		return services.AddScoped<ISynchronizationHandler, DamageHistorySynchronizationHandler>();
	}
}
