using System.Security.Cryptography;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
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
	IAuthFlowRepository authFlowRepository)
{
	public async Task<AuthorizationCompletionResult> ExecuteAsync(
		Guid flowId,
		string state,
		bool cancelled,
		CancellationToken cancellationToken = default)
	{
		return await completionCoordinator.ExecuteAsync(
			flowId,
			() => ExecuteCoreAsync(flowId, state, cancelled, CancellationToken.None));
	}

	private async Task<AuthorizationCompletionResult> ExecuteCoreAsync(
		Guid flowId,
		string state,
		bool cancelled,
		CancellationToken cancellationToken)
	{
		if (flowId == Guid.Empty)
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
				externalUserId: null,
				session: null,
				errorCode: "authorization_cancelled",
				cancellationToken);
			_ = await authFlowRepository.RemoveAsync(flowState.Target, flowId, cancellationToken);

			throw new AuthorizationCompletionCancelledException();
		}

		try
		{
			if (flowState.Target == AuthFlowTarget.Server && string.IsNullOrWhiteSpace(flowState.SocialClubId))
			{
				throw new AuthorizationCompletionSocialClubIdRequiredException();
			}

			SessionCredentialsDto session = await identityClient.CreateSessionFromConfirmedAuthFlowAsync(
				flowId,
				cancellationToken);
			UserDto identityUser = await identityClient.GetUserBySessionAsync(session, cancellationToken);

			User user = await userRepository.SaveAsync(
				new UserData(
					identityUser.ExternalId,
					flowState.SocialClubId,
					flowState.DiscordId),
				cancellationToken);
			Session serverSession = await sessionRepository.SaveAsync(
				SessionTarget.Server,
				identityUser.ExternalId,
				user.Id,
				session,
				cancellationToken);

			await PublishStateAsync(
				flowId,
				flowState,
				AuthorizationCompletionStatus.Completed,
				identityUser.ExternalId,
				new SessionCredentialsDto(serverSession.Id, serverSession.Secret),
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
				externalUserId: null,
				session: null,
				errorCode: exception.GetType().Name,
				cancellationToken);

			throw;
		}
	}

	private async Task PublishStateAsync(
		Guid flowId,
		AuthFlowState flowState,
		AuthorizationCompletionStatus status,
		Guid? externalUserId,
		SessionCredentialsDto? session,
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
				externalUserId,
				session is null ? null : new AuthorizationCompletionSession(session.Id, session.Secret),
				errorCode),
			new ServiceEventContext
			{
				CorrelationId = flowState.CorrelationId,
				Origin = "identity.authorization"
			},
			cancellationToken);
	}

	private AuthFlowState UnprotectState(string protectedState)
	{
		try
		{
			var json = dataProtectionProvider
				.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
				.Unprotect(protectedState);

			return JsonSerializer.Deserialize<AuthFlowState>(json)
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
	Guid FlowId,
	AuthFlowState State,
	User User,
	SessionCredentialsDto Session);
