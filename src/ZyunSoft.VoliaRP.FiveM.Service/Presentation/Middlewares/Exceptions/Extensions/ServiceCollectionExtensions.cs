namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Exceptions.Extensions;

/// <summary>
/// Реєструє залежності централізованого обробника винятків.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddExceptionDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddExceptionHandler<ServiceExceptionHandler>();
		return services;
	}
}
