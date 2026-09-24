using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.ExternalIdentifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("player-connection")]
public sealed class PlayerConnectionController(
	UserResolver userResolver,
	CharactersResolver charactersResolver,
	CountryAccessPolicy countryAccessPolicy) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<UserWithCharactersModel>> ConnectAsync(
		[FromBody] PlayerConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		await countryAccessPolicy.EnsureAsync(request.Ip, cancellationToken);

		User user = await userResolver.ResolveAsync(
			new UserConnectionExternalIdentifiers(
				request.FiveM,
				request.License,
				request.Discord),
			cancellationToken);
		IReadOnlyList<CharacterDetails> characters = await charactersResolver.ResolveAsync(
			user.Id,
			cancellationToken);

		return Ok(UserWithCharactersModel.FromDomain(user, characters));
	}
}
