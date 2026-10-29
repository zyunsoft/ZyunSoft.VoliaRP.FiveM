using ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization.UseCases.Apply.Extensions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization.UseCases.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		return services.AddApply();
	}
}
