using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get;
using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.List;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction;

using CharacterContract = ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation.CharacterModel;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("player-connection")]
public sealed class PlayerConnectionController(
	UserResolveWorkflow resolveUser,
	CharacterGetListService getCharacters,
	CountryRestrictionWorkflow countryRestriction) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<PlayerConnectionResponse>> ConnectAsync(
		[FromBody] PlayerConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		await countryRestriction.ExecuteAsync(request.Ip, cancellationToken);

		User user = await resolveUser.ExecuteAsync(
			new UserResolveIdentifiers(
				request.FiveM,
				request.License,
				request.Discord),
			cancellationToken);
		IReadOnlyList<CharacterWithAppearanceItems> characters = await getCharacters.ExecuteAsync(
			new CharacterGetListParameters(user.Id),
			cancellationToken);

		return Ok(new PlayerConnectionResponse
		{
			UserId = user.Id,
			Characters = [.. characters.Select(static character => CharacterContract.FromDomain(
				character.Character,
				character.AppearanceItems))],
		});
	}
}
