using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Sessions;

/// <summary>
/// Перевіряє credentials Identity-сесії та повертає її локального користувача.
/// </summary>
public sealed class ValidateAuthorizationSessionWorkflow(
	IdentityClient identityClient,
	IUserRepository userRepository,
	ISessionRepository sessionRepository)
{
	public async Task<AuthorizationSessionValidationResult> ExecuteAsync(
		AuthorizationSessionCredentials credentials,
		CancellationToken cancellationToken = default)
	{
		if (credentials is null)
		{
			throw new AuthorizationSessionCredentialsRequiredException();
		}

		if (credentials.SessionId == Guid.Empty || string.IsNullOrWhiteSpace(credentials.SessionSecret))
		{
			throw new AuthorizationSessionCredentialsInvalidException();
		}

		Session? serverSession = await sessionRepository.FindAsync(
			SessionTarget.Server,
			credentials.SessionId,
			credentials.SessionSecret,
			cancellationToken) ?? throw new AuthorizationSessionCredentialsInvalidException();
		User user = await userRepository.FindByExternalIdAsync(serverSession.ExternalUserId, cancellationToken)
			?? throw new AuthorizationSessionUserNotFoundException();

		if (serverSession.LastValidatedAt.AddMinutes(5) <= DateTimeOffset.UtcNow)
		{
			SessionCredentialsDto? identitySession = await sessionRepository.FindIdentityCredentialsAsync(
				SessionTarget.Server,
				credentials.SessionId,
				credentials.SessionSecret,
				cancellationToken) ?? throw new AuthorizationSessionCredentialsInvalidException();
			UserDto identityUser = await identityClient.GetUserBySessionAsync(identitySession, cancellationToken);
			if (identityUser.ExternalId != serverSession.ExternalUserId)
			{
				throw new AuthorizationSessionCredentialsInvalidException();
			}

			serverSession = await sessionRepository.RefreshAsync(
				SessionTarget.Server,
				credentials.SessionId,
				credentials.SessionSecret,
				cancellationToken)
				?? throw new AuthorizationSessionCredentialsInvalidException();
		}

		return new AuthorizationSessionValidationResult(
			new SessionCredentialsDto(serverSession.Id, credentials.SessionSecret),
			user);
	}
}

public sealed record AuthorizationSessionCredentials(Guid SessionId, string SessionSecret);

public sealed record AuthorizationSessionValidationResult(SessionCredentialsDto Session, User User);
