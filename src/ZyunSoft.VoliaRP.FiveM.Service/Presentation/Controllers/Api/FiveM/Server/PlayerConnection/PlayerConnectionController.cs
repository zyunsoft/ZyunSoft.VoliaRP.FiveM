using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.ResolveUser;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.CountryAccess;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("api/fivem/server/player-connection")]
public sealed class PlayerConnectionController(
	ResolveUserUseCase resolveUser,
	CountryAccessWorkflow countryAccess) : FiveMControllerBase
{
	[HttpPost]
	public async Task<ActionResult<PlayerConnectionResponse>> ConnectAsync(
		[FromBody] PlayerConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		await countryAccess.ExecuteAsync(request.Ip, cancellationToken);

		User user = await resolveUser.ExecuteAsync(
			new ResolveUserConnectionIdentifiers(
				request.FiveM,
				request.License,
				request.Discord),
			cancellationToken);

		return Ok(new PlayerConnectionResponse
		{
			UserId = user.Id,
		});
	}
}
