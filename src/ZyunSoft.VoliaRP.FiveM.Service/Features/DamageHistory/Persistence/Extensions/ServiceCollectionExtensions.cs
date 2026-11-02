namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Persistence.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		return services.AddScoped<IDamageHistoryRepository, DamageHistoryPersistence>();
	}
}
