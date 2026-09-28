using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Details;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
public sealed class UserConnectionUseCase(
	UserResolver userResolver,
	CharacterDetailsResolver characterDetailsResolver,
	CountryAccessPolicy countryAccessPolicy)
{
	public async Task<UserWithCharactersModel> ExecuteAsync(
		UserConnectionParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		await countryAccessPolicy.EnsureAsync(parameters.Ip, cancellationToken);

		User user = await userResolver.ResolveAsync(
			parameters.FiveM,
			parameters.License,
			parameters.Discord,
			cancellationToken);
		IReadOnlyList<CharacterDetails> characters = await characterDetailsResolver.ResolveAsync(
			user.Id,
			cancellationToken);

		return UserWithCharactersModel.FromDomain(user, characters);
	}
}
