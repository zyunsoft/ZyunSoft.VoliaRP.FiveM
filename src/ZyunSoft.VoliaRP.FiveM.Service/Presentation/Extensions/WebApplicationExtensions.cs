namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;

/// <summary>
/// Підключає HTTP-конвеєр presentation-рівня Service.
/// </summary>
internal static class WebApplicationExtensions
{
	/// <summary>
	/// Підключає локалізацію, статичні файли та авторизацію у визначеному порядку.
	/// </summary>
	internal static WebApplication UsePresentation(this WebApplication application, RequestLocalizationOptions localizationOptions)
	{
		ArgumentNullException.ThrowIfNull(application);
		ArgumentNullException.ThrowIfNull(localizationOptions);

		_ = application.UseRequestLocalization(localizationOptions);
		_ = application.UseStaticFiles();
		_ = application.UseAuthentication();
		_ = application.UseAuthorization();

		return application;
	}
}
