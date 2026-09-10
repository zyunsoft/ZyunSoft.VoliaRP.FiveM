using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

/// <summary>
/// Базовий контролер захищеного API для FiveM сервера.
/// </summary>
[ApiController]
[Authorize(AuthenticationSchemes = ServiceApiAuthenticationDefaults.SchemeName)]
[Route("api/fivem")]
public abstract class FiveMControllerBase : ControllerBase;
