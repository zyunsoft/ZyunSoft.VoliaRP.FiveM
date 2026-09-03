using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Exceptions.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

/// <summary>
/// Реєструє залежності middleware-рівня Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddMiddlewareDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddExceptionDependencies();
	}
}
