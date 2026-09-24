using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.ExternalIdentifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.ExternalIdentifiers;

/// <summary>
/// Ідентифікатори, отримані під час конкретного підключення до FiveM.
/// Частина ідентифікаторів може бути тимчасово відсутньою.
/// </summary>
public sealed record UserConnectionExternalIdentifiers
{
	public UserConnectionExternalIdentifiers(string? fivem, string license, string? discord)
	{
		FiveM = UserExternalIdentifierNormalizer.NormalizeOptional(fivem);
		License = UserExternalIdentifierNormalizer.NormalizeRequired(license);
		Discord = UserExternalIdentifierNormalizer.NormalizeOptional(discord);
	}

	public string? FiveM { get; }

	public string License { get; }

	public string? Discord { get; }

	public UserExternalIdentifiers ToUserExternalIdentifiers()
	{
		if (FiveM is null)
		{
			throw new UserFiveMIdentifierRequiredException();
		}

		if (Discord is null)
		{
			throw new UserDiscordIdentifierRequiredException();
		}

		return new UserExternalIdentifiers(FiveM, License, Discord);
	}
}
