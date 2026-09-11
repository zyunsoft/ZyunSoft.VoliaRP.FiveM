using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Conventions.Routes;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

/// <summary>
/// Комбінує маршрути базових FiveM-контролерів із маршрутом конкретного контролера.
/// </summary>
internal sealed class FiveMControllerRouteConvention : ControllerRouteConvention<FiveMControllerBase>;
