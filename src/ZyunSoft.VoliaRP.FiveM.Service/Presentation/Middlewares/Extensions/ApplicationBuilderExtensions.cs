namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

/// <summary>
/// Підключає власні middleware Service. Нові middleware додаються тут у визначеному порядку.
/// </summary>
internal static class ApplicationBuilderExtensions
{
	internal static IApplicationBuilder UseServiceMiddlewares(this IApplicationBuilder application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application;
	}
}
