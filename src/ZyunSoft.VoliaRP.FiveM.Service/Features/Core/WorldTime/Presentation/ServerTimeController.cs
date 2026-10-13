using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.WorldTime.Presentation;

/// <summary>
/// Повертає поточний час ігрового світу для FiveM сервера.
/// </summary>
[Route("time")]
public sealed class ServerTimeController(WorldTimeProvider worldTimeProvider) : ServerControllerBase
{
	[HttpGet]
	public ActionResult<WorldTimeModel> Get()
	{
		return Ok(WorldTimeModel.From(worldTimeProvider.GetCurrentTime()));
	}
}
