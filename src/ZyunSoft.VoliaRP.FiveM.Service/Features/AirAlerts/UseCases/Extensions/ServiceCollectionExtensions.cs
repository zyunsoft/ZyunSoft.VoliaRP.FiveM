using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Extensions;

/// <summary>Реєструє сценарії повітряних тривог і їх періодичний запуск.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddSynchronize()
			.AddPresentation(configuration);
	}
}
