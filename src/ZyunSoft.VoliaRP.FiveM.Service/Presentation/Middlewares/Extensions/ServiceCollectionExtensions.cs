using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.ServiceErrorHandler.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

/// <summary>
/// Реєструє залежності middleware-рівня Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMiddlewares(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddServiceErrorHandler();
	}
}
