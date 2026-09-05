using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Presentation.Middleware.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Presentation.Extensions;

/// <summary>
/// Підключає presentation-залежності фічі country access.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UsePresentation(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseMiddlewares();
	}
}
