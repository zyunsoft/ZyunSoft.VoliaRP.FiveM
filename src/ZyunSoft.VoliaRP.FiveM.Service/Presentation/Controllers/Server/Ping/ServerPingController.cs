using Microsoft.AspNetCore.Mvc;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Ping;

/// <summary>
/// Перевіряє доступність захищеного server API для FiveM-ресурсу.
/// </summary>
[Route("api/server/ping")]
public sealed class ServerPingController : ServerControllerBase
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
