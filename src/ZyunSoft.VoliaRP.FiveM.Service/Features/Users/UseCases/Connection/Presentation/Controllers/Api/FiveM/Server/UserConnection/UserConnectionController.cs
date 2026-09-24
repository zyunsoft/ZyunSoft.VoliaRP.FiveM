using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Presentation.Controllers.Api.FiveM.Server.UserConnection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("user-connection")]
public sealed class UserConnectionController(UserConnectionUseCase userConnectionUseCase) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<UserWithCharactersModel>> ConnectAsync(
		[FromBody] UserConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		UserWithCharactersModel result = await userConnectionUseCase.ExecuteAsync(
			request.ToParameters(),
			cancellationToken);

		return Ok(result);
	}
}
