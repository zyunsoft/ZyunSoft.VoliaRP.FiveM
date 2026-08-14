using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

public interface ISessionRepository
{
	Task<Session> SaveAsync(
		SessionTarget target,
		IdentityUserId identityUserId,
		UserId userId,
		SessionCredentialsDto identitySession,
		CancellationToken cancellationToken = default);

	Task<Session?> FindAsync(
		SessionTarget target,
		SessionId sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<SessionRecovery?> RecoverAsync(
		SessionTarget target,
		SessionId sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<Session> RestoreAsync(
		SessionRecovery recovery,
		CancellationToken cancellationToken = default);

	Task<SessionCredentialsDto?> FindIdentityCredentialsAsync(
		SessionTarget target,
		SessionId sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<Session?> RefreshAsync(
		SessionTarget target,
		SessionId sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<bool> RevokeAsync(
		SessionTarget target,
		SessionId sessionId,
		CancellationToken cancellationToken = default);

	Task<IReadOnlyList<Session>> RevokeByIdentitySessionIdAsync(
		IdentitySessionId identitySessionId,
		CancellationToken cancellationToken = default);
}
