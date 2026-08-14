using System.Security.Cryptography;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence;

/// <summary>
/// Створює непрозорий клієнтський token, за яким можна відновити втрачену Redis-сесію.
/// </summary>
internal sealed class SessionRecoveryTokenProtector(
	IDataProtectionProvider dataProtectionProvider,
	JsonSerializerOptions serializerOptions)
{
	private const string ProtectionPurpose = "VoliaRP.Sessions.RecoveryToken.v1";
	private readonly IDataProtector protector = dataProtectionProvider.CreateProtector(ProtectionPurpose);

	public string Protect(Session session, SessionCredentialsDto identityCredentials)
	{
		ArgumentNullException.ThrowIfNull(session);
		ArgumentNullException.ThrowIfNull(identityCredentials);

		SessionRecoveryToken token = new(
			session.Id.Value,
			session.IdentityUserId.Value,
			session.UserId.Value,
			session.Target,
			session.CreatedAt,
			identityCredentials.Id,
			identityCredentials.Secret);
		return protector.Protect(JsonSerializer.Serialize(token, serializerOptions));
	}

	public SessionRecovery? Unprotect(
		SessionTarget target,
		SessionId sessionId,
		string protectedToken)
	{
		try
		{
			var json = protector.Unprotect(protectedToken);
			SessionRecoveryToken? token = JsonSerializer.Deserialize<SessionRecoveryToken>(json, serializerOptions);
			if (token is null
				|| token.SessionId == Guid.Empty
				|| token.SessionId != sessionId.Value
				|| token.Target != target
				|| token.IdentityUserId == Guid.Empty
				|| token.UserId <= 0
				|| token.IdentitySessionId == Guid.Empty
				|| string.IsNullOrWhiteSpace(token.IdentitySessionSecret))
			{
				return null;
			}

			DateTimeOffset now = DateTimeOffset.UtcNow;
			Session session = new(
				new SessionId(token.SessionId),
				protectedToken,
				new IdentityUserId(token.IdentityUserId),
				new UserId(token.UserId),
				token.Target,
				SessionStatus.Active,
				token.CreatedAt,
				now,
				now.Add(SessionCache.SessionLifetime));
			SessionCredentialsDto identityCredentials = new(
				token.IdentitySessionId,
				token.IdentitySessionSecret);

			return new SessionRecovery(session, identityCredentials);
		}
		catch (Exception exception) when (exception is CryptographicException or JsonException)
		{
			return null;
		}
	}

	private sealed record SessionRecoveryToken(
		Guid SessionId,
		Guid IdentityUserId,
		long UserId,
		SessionTarget Target,
		DateTimeOffset CreatedAt,
		Guid IdentitySessionId,
		string IdentitySessionSecret);
}
