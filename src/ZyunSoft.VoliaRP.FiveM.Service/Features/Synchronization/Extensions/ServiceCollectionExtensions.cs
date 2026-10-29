using ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization.UseCases.Extensions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronization(this IServiceCollection services)
	{
		return services.AddUseCases();
	}
}
