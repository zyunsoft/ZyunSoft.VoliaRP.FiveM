using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("api/fivem/server/player-connection")]
public sealed class PlayerConnectionController(
	ResolveUserWorkflow resolveUser,
	CountryRestrictionWorkflow countryRestriction) : FiveMControllerBase
{
	[HttpPost]
	public async Task<ActionResult<PlayerConnectionResponse>> ConnectAsync(
		[FromBody] PlayerConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		await countryRestriction.ExecuteAsync(request.Ip, cancellationToken);

		User user = await resolveUser.ExecuteAsync(
			new ResolveUserIdentifiers(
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
