namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.ServiceErrorHandler.Extensions;

/// <summary>
/// Реєструє сервісний обробник помилок.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddServiceErrorHandler(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddExceptionHandler<ServiceErrorHandler>();
		return services;
	}
}
