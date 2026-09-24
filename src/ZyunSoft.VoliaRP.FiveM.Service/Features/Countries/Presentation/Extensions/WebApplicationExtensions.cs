using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Presentation.Middleware.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Presentation.Extensions;

/// <summary>
/// Підключає presentation-залежності фічі країн.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UsePresentation(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseMiddlewares();
	}
}
