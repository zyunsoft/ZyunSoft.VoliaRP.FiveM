using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.Extensions;

/// <summary>
/// Компонує presentation-підключення security workflow-ів.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseSecurity(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseCountryRestriction();
	}
}
