using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation;

/// <summary>
/// Базовий контролер API фічі подій.
/// </summary>
[Route("events")]
public abstract class EventsControllerBase : ServerControllerBase;
