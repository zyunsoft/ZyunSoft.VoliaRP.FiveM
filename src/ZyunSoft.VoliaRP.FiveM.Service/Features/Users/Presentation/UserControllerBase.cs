using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Presentation;

/// <summary>
/// Базовий контролер для HTTP-контролерів фічі users.
/// </summary>
[Route("users")]
public abstract class UserControllerBase : ServerControllerBase;
