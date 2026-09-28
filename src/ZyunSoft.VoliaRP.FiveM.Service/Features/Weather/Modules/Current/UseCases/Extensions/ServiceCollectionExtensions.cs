using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Extensions;

/// <summary>
/// Реєструє сценарії поточної погоди.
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
			.AddSynchronize()
			.AddPresentation(configuration);
	}
}
