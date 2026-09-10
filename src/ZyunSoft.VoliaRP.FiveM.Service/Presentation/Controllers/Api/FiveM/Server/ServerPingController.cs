using Microsoft.AspNetCore.Mvc;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Перевіряє доступність захищеного server API для FiveM-ресурсу.
/// </summary>
[Route("ping")]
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
