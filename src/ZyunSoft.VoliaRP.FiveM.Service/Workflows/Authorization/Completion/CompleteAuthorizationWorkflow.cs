using System.Security.Cryptography;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Constants;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Completion;

/// <summary>
/// Завершує Identity authorization flow після redirect callback.
/// </summary>
public sealed class CompleteAuthorizationWorkflow(
	IdentityClient identityClient,
	IUserRepository userRepository,
	IDataProtectionProvider dataProtectionProvider,
	ServiceEventPublisher serviceEventPublisher,
	AuthorizationCompletionCoordinator completionCoordinator,
	ISessionRepository sessionRepository,
	IAuthFlowRepository authFlowRepository,
	JsonSerializerOptions jsonSerializerOptions)
{
	public async Task<AuthorizationCompletionResult> ExecuteAsync(
		AuthFlowId flowId,
		string state,
		bool cancelled,
		CancellationToken cancellationToken = default)
	{
		return await completionCoordinator.ExecuteAsync(
			flowId,
			() => ExecuteCoreAsync(flowId, state, cancelled, cancellationToken));
	}

	private async Task<AuthorizationCompletionResult> ExecuteCoreAsync(
		AuthFlowId flowId,
		string state,
		bool cancelled,
		CancellationToken cancellationToken)
	{
		if (flowId.Value == Guid.Empty)
		{
			throw new AuthorizationCompletionFlowIdRequiredException();
		}

		if (string.IsNullOrWhiteSpace(state))
		{
			throw new AuthorizationCompletionStateRequiredException();
		}

		AuthFlowState flowState = UnprotectState(state);
		if (cancelled)
		{
			await PublishStateAsync(
				flowId,
				flowState,
				AuthorizationCompletionStatus.Cancelled,
				identityUserId: null,
				userId: null,
				session: null,
				errorCode: AuthorizationErrorCodes.Cancelled,
				cancellationToken);
			_ = await authFlowRepository.RemoveAsync(flowState.Target, flowId, cancellationToken);

			throw new AuthorizationCompletionCancelledException();
		}

		try
		{
			if (flowState.Target == AuthFlowTarget.Server && flowState.SocialClubId is null)
			{
				throw new AuthorizationCompletionSocialClubIdRequiredException();
			}

			SessionCredentialsDto session = await identityClient.CreateSessionFromConfirmedAuthFlowAsync(
				flowId.Value,
				cancellationToken);
			UserDto identityUser = await identityClient.GetUserBySessionAsync(session, cancellationToken);
			DiscordId identityDiscordId = GetDiscordId(identityUser);
			if (flowState.DiscordId is not null && flowState.DiscordId != identityDiscordId)
			{
				throw new AuthorizationCompletionDiscordIdMismatchException();
			}

			User user = await userRepository.SaveAsync(
				new UserData(
					new IdentityUserId(identityUser.ExternalId),
					flowState.SocialClubId,
					identityDiscordId),
				cancellationToken);
			Session serverSession = await sessionRepository.SaveAsync(
				SessionTarget.Server,
				new IdentityUserId(identityUser.ExternalId),
				user.Id,
				session,
				cancellationToken);

			await PublishStateAsync(
				flowId,
				flowState,
				AuthorizationCompletionStatus.Completed,
				new IdentityUserId(identityUser.ExternalId),
				user.Id,
				new AuthorizationCompletionSession(serverSession.Id, serverSession.Secret),
				errorCode: null,
				cancellationToken);
			_ = await authFlowRepository.RemoveAsync(flowState.Target, flowId, cancellationToken);

			return new AuthorizationCompletionResult(
				flowId,
				flowState,
				user,
				session);
		}
		catch (OperationCanceledException)
		{
			throw;
		}
		catch (Exception exception)
		{
			await PublishStateAsync(
				flowId,
				flowState,
				AuthorizationCompletionStatus.Failed,
				identityUserId: null,
				userId: null,
				session: null,
				errorCode: ResolveErrorCode(exception),
				cancellationToken);

			throw;
		}
	}

	private async Task PublishStateAsync(
		AuthFlowId flowId,
		AuthFlowState flowState,
		AuthorizationCompletionStatus status,
		IdentityUserId? identityUserId,
		UserId? userId,
		AuthorizationCompletionSession? session,
		string? errorCode,
		CancellationToken cancellationToken)
	{
		if (flowState.Target != AuthFlowTarget.Server)
		{
			return;
		}

		_ = await serviceEventPublisher.PublishAsync(
			new AuthorizationCompletionStateChangedPayload(
				flowId,
				flowState.Target,
				flowState.CorrelationId,
				status,
				identityUserId,
				userId,
				session,
				errorCode),
			new ServiceEventContext
			{
				CorrelationId = flowState.CorrelationId.Value,
				Origin = "identity.authorization"
			},
			cancellationToken);
	}

	private static string ResolveErrorCode(Exception exception)
	{
		return exception switch
		{
			UserDataMismatchException or
			UserSocialClubIdAlreadyAssignedException or
			UserDiscordIdAlreadyAssignedException or
			AuthorizationCompletionDiscordIdMismatchException => AuthorizationErrorCodes.IdentifierMismatch,
			_ => exception.GetType().Name
		};
	}

	private static DiscordId GetDiscordId(UserDto identityUser)
	{
		ArgumentNullException.ThrowIfNull(identityUser);
		UserExternalAccountDto? discordAccount = identityUser.ExternalAccounts.FirstOrDefault(
			account => account.Provider == AuthenticationProviders.Discord);
		if (discordAccount is null || string.IsNullOrWhiteSpace(discordAccount.ProviderId))
		{
			throw new AuthorizationCompletionDiscordIdRequiredException();
		}

		return new DiscordId(discordAccount.ProviderId);
	}

	private AuthFlowState UnprotectState(string protectedState)
	{
		try
		{
			var json = dataProtectionProvider
				.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
				.Unprotect(protectedState);

			return JsonSerializer.Deserialize<AuthFlowState>(json, jsonSerializerOptions)
				?? throw new AuthorizationCompletionStateInvalidException();
		}
		catch (AuthorizationCompletionStateInvalidException)
		{
			throw;
		}
		catch (Exception exception) when (exception is CryptographicException or JsonException)
		{
			throw new AuthorizationCompletionStateInvalidException();
		}
	}
}

public sealed record AuthorizationCompletionResult(
	AuthFlowId FlowId,
	AuthFlowState State,
	User User,
	SessionCredentialsDto Session);
