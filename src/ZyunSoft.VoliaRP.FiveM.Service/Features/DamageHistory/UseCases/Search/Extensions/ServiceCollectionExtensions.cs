namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Search.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSearch(this IServiceCollection services)
	{
		return services.AddScoped<DamageHistorySearchUseCase>();
	}
}
