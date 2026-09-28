using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Presentation;

/// <summary>
/// Базовий контролер API погоди для FiveM.
/// </summary>
[Route("weather")]
public abstract class WeatherControllerBase : ServerControllerBase;
