namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

/// <summary>
/// Підключає власні middleware Service. Нові middleware додаються тут у визначеному порядку.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseMiddlewares(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		_ = application.UseExceptionHandler();
		return application;
	}
}
