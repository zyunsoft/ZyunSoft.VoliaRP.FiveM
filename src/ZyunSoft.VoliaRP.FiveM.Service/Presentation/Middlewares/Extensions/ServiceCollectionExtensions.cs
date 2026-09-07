using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Exceptions.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

/// <summary>
/// Реєструє залежності middleware-рівня Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMiddleware(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddException();
	}
}
