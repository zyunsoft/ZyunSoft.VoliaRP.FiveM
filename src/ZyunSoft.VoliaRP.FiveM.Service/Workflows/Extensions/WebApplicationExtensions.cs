namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Підключає web-поведінку workflow-рівня.
/// </summary>
internal static class WebApplicationExtensions
{
	/// <summary>
	/// Підключає workflow-поведінку до HTTP-конвеєра.
	/// </summary>
	internal static WebApplication UseWorkflows(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application;
	}
}
