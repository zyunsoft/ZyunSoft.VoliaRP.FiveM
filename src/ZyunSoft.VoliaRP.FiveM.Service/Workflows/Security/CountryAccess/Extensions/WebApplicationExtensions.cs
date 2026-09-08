using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Extensions;

/// <summary>
/// Підключає workflow перевірки доступу за країною.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseCountryAccess(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UsePresentation();
	}
}
