using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Перевіряє доступність захищеного server API для FiveM-ресурсу.
/// </summary>
[Route("api/fivem/server/ping")]
public sealed class ServerPingController : FiveMControllerBase
{
	[HttpGet]
	public IActionResult Get()
	{
		return Ok(new
		{
			status = "ready"
		});
	}
}
