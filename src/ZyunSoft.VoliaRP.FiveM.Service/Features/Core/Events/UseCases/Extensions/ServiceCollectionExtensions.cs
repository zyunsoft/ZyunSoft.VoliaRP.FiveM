using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Acknowledge.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Cleanup.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Poll.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Extensions;

/// <summary>
/// Реєструє сценарії фічі подій та їхні вхідні адаптери.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddPoll()
			.AddAcknowledge()
			.AddCleanup(configuration);
	}
}
