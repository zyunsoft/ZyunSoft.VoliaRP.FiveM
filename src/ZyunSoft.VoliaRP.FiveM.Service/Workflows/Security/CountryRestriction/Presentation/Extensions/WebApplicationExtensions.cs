using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation.Middleware.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation.Extensions;

/// <summary>
/// Підключає presentation-залежності перевірки обмежень країни.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UsePresentation(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseMiddlewares();
	}
}
