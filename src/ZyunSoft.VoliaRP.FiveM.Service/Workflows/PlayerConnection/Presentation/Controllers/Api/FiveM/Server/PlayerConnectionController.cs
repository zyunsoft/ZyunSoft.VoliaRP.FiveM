using System.Text.Json;

using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("api/fivem/server/player-connection")]
public sealed class PlayerConnectionController(
	PlayerConnectionWorkflow workflow,
	JsonSerializerOptions serializerOptions) : FiveMControllerBase
{
	[HttpPost]
	public async Task<ActionResult<PlayerConnectionResponse>> ConnectAsync(
		[FromBody] PlayerConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		User user = await workflow.ExecuteAsync(
			new UserIdentifiers(
				request.FiveM ?? string.Empty,
				request.License ?? string.Empty,
				request.Discord ?? string.Empty),
			cancellationToken);

		return Ok(new PlayerConnectionResponse
		{
			UserId = user.Id,
			State = UserStateSnapshotFactory.Create(
				user.Id,
				user.Data.State,
				user.Data.UpdatedAt,
				serializerOptions)
		});
	}
}
