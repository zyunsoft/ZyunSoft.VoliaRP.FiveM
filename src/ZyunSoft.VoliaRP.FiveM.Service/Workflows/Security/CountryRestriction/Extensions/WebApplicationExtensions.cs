using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Extensions;

/// <summary>
/// Підключає workflow перевірки обмежень країни.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseCountryRestriction(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UsePresentation();
	}
}
