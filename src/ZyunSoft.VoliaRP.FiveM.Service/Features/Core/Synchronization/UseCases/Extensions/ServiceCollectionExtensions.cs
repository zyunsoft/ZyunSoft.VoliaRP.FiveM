using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Apply.Extensions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		return services.AddApply();
	}
}
