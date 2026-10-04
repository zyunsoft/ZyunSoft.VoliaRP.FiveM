using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Presentation;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("connection")]
public sealed class UserConnectionController(UserConnectionUseCase userConnectionUseCase) : UserControllerBase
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
