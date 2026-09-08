using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Компонує presentation-підключення workflow-рівня.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseWorkflows(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseSecurity();
	}
}
