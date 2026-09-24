using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
public sealed class UserConnectionUseCase(
	UserResolver userResolver,
	CharactersResolver charactersResolver,
	CountryAccessPolicy countryAccessPolicy)
{
	public async Task<UserWithCharactersModel> ExecuteAsync(
		UserConnectionParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);
		ArgumentNullException.ThrowIfNull(parameters.Identifiers);

		await countryAccessPolicy.EnsureAsync(parameters.Ip, cancellationToken);

		User user = await userResolver.ResolveAsync(
			parameters.Identifiers,
			cancellationToken);
		IReadOnlyList<CharacterDetails> characters = await charactersResolver.ResolveAsync(
			user.Id,
			cancellationToken);

		return UserWithCharactersModel.FromDomain(user, characters);
	}
}
