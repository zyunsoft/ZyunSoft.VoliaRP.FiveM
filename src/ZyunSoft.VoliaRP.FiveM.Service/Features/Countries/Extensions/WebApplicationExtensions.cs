using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Extensions;

/// <summary>
/// Підключає web-поведінку фічі країн.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseCountries(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UsePresentation();
	}
}
