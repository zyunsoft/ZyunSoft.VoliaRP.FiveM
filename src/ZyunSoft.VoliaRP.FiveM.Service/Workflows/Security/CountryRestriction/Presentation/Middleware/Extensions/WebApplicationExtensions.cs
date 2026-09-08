namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation.Middleware.Extensions;

/// <summary>
/// Підключає middleware workflow перевірки обмежень країни.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseMiddlewares(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		_ = application.UseMiddleware<CountryRestrictionMiddleware>();
		return application;
	}
}
