using System.Security.Cryptography;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient.Contracts.Dtos.AuthFlow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Completion;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Events;

/// <summary>
/// Обробляє фонові delivery-події authorization flow від Identity.
/// </summary>
public sealed class ProcessAuthorizationFlowEventWorkflow(
	IDataProtectionProvider dataProtectionProvider,
	ServiceEventPublisher serviceEventPublisher,
	CompleteAuthorizationWorkflow completeAuthorizationWorkflow,
	IAuthFlowRepository authFlowRepository)
{
	public async Task ProcessConfirmedAsync(
		AuthFlowDeliveryDto delivery,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(delivery);

		if (delivery.FlowId == Guid.Empty || string.IsNullOrWhiteSpace(delivery.State))
		{
			return;
		}

		_ = await completeAuthorizationWorkflow.ExecuteAsync(
			delivery.FlowId,
			delivery.State,
			cancelled: false,
			cancellationToken);
	}

	public Task ProcessCancelledAsync(
		AuthFlowLifecycleDeliveryDto delivery,
		CancellationToken cancellationToken = default)
	{
		return ProcessLifecycleAsync(
			delivery,
			AuthorizationCompletionStatus.Cancelled,
			"authorization_cancelled",
			cancellationToken);
	}

	public Task ProcessExpiredAsync(
		AuthFlowLifecycleDeliveryDto delivery,
		CancellationToken cancellationToken = default)
	{
		return ProcessLifecycleAsync(
			delivery,
			AuthorizationCompletionStatus.Failed,
			"authorization_expired",
			cancellationToken);
	}

	private async Task ProcessLifecycleAsync(
		AuthFlowLifecycleDeliveryDto delivery,
		AuthorizationCompletionStatus status,
		string errorCode,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(delivery);

		if (delivery.FlowId == Guid.Empty || string.IsNullOrWhiteSpace(delivery.State))
		{
			return;
		}

		AuthFlowState state;
		try
		{
			var json = dataProtectionProvider
				.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
				.Unprotect(delivery.State);

			state = JsonSerializer.Deserialize<AuthFlowState>(json)!;
		}
		catch (Exception exception) when (exception is CryptographicException or JsonException)
		{
			return;
		}

		if (state is null || state.Target != AuthFlowTarget.Server)
		{
			return;
		}

		_ = await serviceEventPublisher.PublishAsync(
			new AuthorizationCompletionStateChangedPayload(
				delivery.FlowId,
				state.Target,
				state.CorrelationId,
				status,
				ExternalUserId: null,
				Session: null,
				ErrorCode: errorCode),
			new ServiceEventContext
			{
				CorrelationId = state.CorrelationId,
				Origin = "identity.authorization"
			},
			cancellationToken);
		_ = await authFlowRepository.RemoveAsync(state.Target, delivery.FlowId, cancellationToken);
	}
}
