using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

public interface ISessionRepository
{
	Task<Session> SaveAsync(
		SessionTarget target,
		Guid externalUserId,
		long userId,
		SessionCredentialsDto identitySession,
		CancellationToken cancellationToken = default);

	Task<Session?> FindAsync(
		SessionTarget target,
		Guid sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<SessionCredentialsDto?> FindIdentityCredentialsAsync(
		SessionTarget target,
		Guid sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<Session?> RefreshAsync(
		SessionTarget target,
		Guid sessionId,
		string secret,
		CancellationToken cancellationToken = default);

	Task<bool> RevokeAsync(
		SessionTarget target,
		Guid sessionId,
		CancellationToken cancellationToken = default);

	Task<IReadOnlyList<Session>> RevokeByIdentitySessionIdAsync(Guid identitySessionId, CancellationToken cancellationToken = default);
}
