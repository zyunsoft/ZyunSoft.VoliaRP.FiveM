using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Extensions;

/// <summary>
/// Компонує presentation-підключення фічі country access.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseCountryAccess(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UsePresentation();
	}
}
