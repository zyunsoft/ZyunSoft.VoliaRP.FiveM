namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Presentation.Middleware.Extensions;

/// <summary>
/// Підключає middleware workflow перевірки доступу за країною.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseMiddlewares(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		_ = application.UseMiddleware<CountryAccessMiddleware>();
		return application;
	}
}
