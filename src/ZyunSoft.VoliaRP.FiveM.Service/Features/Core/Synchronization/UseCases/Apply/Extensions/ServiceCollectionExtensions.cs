namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Apply.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApply(this IServiceCollection services)
	{
		return services.AddScoped<SynchronizationApplyUseCase>();
	}
}
