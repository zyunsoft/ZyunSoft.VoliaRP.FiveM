using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get.Presentation.Controllers.Api.FiveM.Players.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.GetList;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("player-connection")]
public sealed class PlayerConnectionController(
	UserResolveUseCase resolveUser,
	CharacterGetListUseCase getCharacters,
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
			new UserResolveExternalIdentifiers(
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
			Characters = [.. characters.Select(static character => CharacterResponse.FromDomain(character))],
		});
	}
}
