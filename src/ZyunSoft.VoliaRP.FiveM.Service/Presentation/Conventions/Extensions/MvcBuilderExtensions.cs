using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Conventions.Routes.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Conventions.Extensions;

/// <summary>
/// Реєструє всі MVC-конвенції presentation-рівня.
/// </summary>
internal static class MvcBuilderExtensions
{
	internal static IMvcBuilder AddConventions(this IMvcBuilder mvcBuilder)
	{
		ArgumentNullException.ThrowIfNull(mvcBuilder);

		return mvcBuilder.AddRoutes();
	}
}
