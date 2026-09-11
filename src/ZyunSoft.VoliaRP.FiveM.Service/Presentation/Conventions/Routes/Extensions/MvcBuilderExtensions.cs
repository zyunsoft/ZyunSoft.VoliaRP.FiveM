using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Conventions.Routes.Extensions;

/// <summary>
/// Реєструє route-конвенції presentation-рівня.
/// </summary>
internal static class MvcBuilderExtensions
{
	internal static IMvcBuilder AddRoutes(this IMvcBuilder mvcBuilder)
	{
		ArgumentNullException.ThrowIfNull(mvcBuilder);

		_ = mvcBuilder.AddMvcOptions(options =>
		{
			options.Conventions.Add(new FiveMControllerRouteConvention());
		});

		return mvcBuilder;
	}
}
