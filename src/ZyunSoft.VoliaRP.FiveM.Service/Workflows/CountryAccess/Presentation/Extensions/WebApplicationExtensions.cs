using ZyunSoft.VoliaRP.FiveM.Service.Workflows.CountryAccess.Presentation.Middleware.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.CountryAccess.Presentation.Extensions;

/// <summary>
/// Підключає presentation-залежності перевірки доступу за країною.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UsePresentation(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseMiddlewares();
	}
}
