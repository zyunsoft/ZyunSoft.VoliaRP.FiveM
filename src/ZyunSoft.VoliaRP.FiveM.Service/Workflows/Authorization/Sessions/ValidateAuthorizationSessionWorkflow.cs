using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

using IdentitySessionUnavailableException = ZyunSoft.Identity.ApiClient.Exceptions.SessionUnavailableException;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Sessions;

/// <summary>
/// Перевіряє credentials Identity-сесії та повертає її локального користувача.
/// </summary>
public sealed class ValidateAuthorizationSessionWorkflow(
	IdentityClient identityClient,
	IUserRepository userRepository,
	ISessionRepository sessionRepository)
{
	private static readonly TimeSpan RegularValidationLifetime = TimeSpan.FromMinutes(5);
	private static readonly TimeSpan FreshValidationLifetime = TimeSpan.FromSeconds(5);

	public async Task<AuthorizationSessionValidationResult> ExecuteAsync(
		AuthorizationSessionCredentials credentials,
		CancellationToken cancellationToken = default)
	{
		if (credentials is null)
		{
			throw new AuthorizationSessionCredentialsRequiredException();
		}

		if (credentials.SessionId.Value == Guid.Empty
			|| string.IsNullOrWhiteSpace(credentials.SessionSecret)
			|| credentials.SessionSecret.Length > 4096
			|| string.IsNullOrWhiteSpace(credentials.SocialClubId.Value)
			|| credentials.SocialClubId.Value.Length > 128
			|| (credentials.DiscordId is not null
				&& (string.IsNullOrWhiteSpace(credentials.DiscordId.Value.Value)
					|| credentials.DiscordId.Value.Value.Length > 64)))
		{
			throw new AuthorizationSessionCredentialsInvalidException();
		}

		Session? serverSession = await sessionRepository.FindAsync(
			SessionTarget.Server,
			credentials.SessionId,
			credentials.SessionSecret,
			cancellationToken);

		SessionRecovery? recovery = null;
		var identitySessionValidated = false;
		if (serverSession is null)
		{
			recovery = await sessionRepository.RecoverAsync(
				SessionTarget.Server,
				credentials.SessionId,
				credentials.SessionSecret,
				cancellationToken) ?? throw new AuthorizationSessionCredentialsInvalidException();
			UserDto identityUser = await GetIdentityUserAsync(recovery.IdentityCredentials, cancellationToken);
			EnsureIdentityUser(identityUser, recovery.Session.IdentityUserId);
			serverSession = recovery.Session;
			identitySessionValidated = true;
		}

		TimeSpan validationLifetime = credentials.RequireFreshIdentityValidation
			? FreshValidationLifetime
			: RegularValidationLifetime;
		if (!identitySessionValidated
			&& serverSession.LastValidatedAt.Add(validationLifetime) <= DateTimeOffset.UtcNow)
		{
			SessionCredentialsDto? identitySession = await sessionRepository.FindIdentityCredentialsAsync(
				SessionTarget.Server,
				credentials.SessionId,
				credentials.SessionSecret,
				cancellationToken) ?? throw new AuthorizationSessionCredentialsInvalidException();
			UserDto identityUser = await GetIdentityUserAsync(identitySession, cancellationToken);
			EnsureIdentityUser(identityUser, serverSession.IdentityUserId);

			serverSession = await sessionRepository.RefreshAsync(
				SessionTarget.Server,
				credentials.SessionId,
				credentials.SessionSecret,
				cancellationToken)
				?? throw new AuthorizationSessionCredentialsInvalidException();
		}

		User user = await userRepository.FindByIdentityUserIdAsync(serverSession.IdentityUserId, cancellationToken)
			?? throw new AuthorizationSessionUserNotFoundException();
		if (user.Id != serverSession.UserId)
		{
			throw new AuthorizationSessionCredentialsInvalidException();
		}
		EnsurePlayerIdentifiers(user, credentials);
		if (recovery is not null)
		{
			serverSession = await sessionRepository.RestoreAsync(recovery, cancellationToken);
		}

		return new AuthorizationSessionValidationResult(serverSession, user);
	}

	private async Task<UserDto> GetIdentityUserAsync(
		SessionCredentialsDto identitySession,
		CancellationToken cancellationToken)
	{
		try
		{
			return await identityClient.GetUserBySessionAsync(identitySession, cancellationToken);
		}
		catch (IdentitySessionUnavailableException)
		{
			throw new AuthorizationSessionCredentialsInvalidException();
		}
	}

	private static void EnsureIdentityUser(UserDto identityUser, IdentityUserId expectedIdentityUserId)
	{
		if (identityUser.ExternalId != expectedIdentityUserId.Value)
		{
			throw new AuthorizationSessionCredentialsInvalidException();
		}
	}

	private static void EnsurePlayerIdentifiers(User user, AuthorizationSessionCredentials credentials)
	{
		if (user.Data.SocialClubId is null
			|| user.Data.SocialClubId.Value != credentials.SocialClubId
			|| (credentials.DiscordId is not null && user.Data.DiscordId != credentials.DiscordId.Value))
		{
			throw new AuthorizationSessionIdentifierMismatchException();
		}
	}
}

public sealed record AuthorizationSessionCredentials(
	SessionId SessionId,
	string SessionSecret,
	SocialClubId SocialClubId,
	DiscordId? DiscordId,
	bool RequireFreshIdentityValidation);

public sealed record AuthorizationSessionValidationResult(Session Session, User User);
