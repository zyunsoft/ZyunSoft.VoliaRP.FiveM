using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents;

/// <summary>
/// Передає Identity-події, для яких ще немає окремого локального DTO.
/// </summary>
public sealed class DispatchIdentityEventWorkflow(ServiceEventPublisher serviceEventPublisher)
{
	public async Task ExecuteAsync(
		string eventType,
		Guid deliveryId,
		int attempt,
		JsonElement payload,
		CancellationToken cancellationToken = default)
	{
		if (string.IsNullOrWhiteSpace(eventType))
		{
			throw new ArgumentException("Тип події Identity є обов'язковим.", nameof(eventType));
		}

		if (deliveryId == Guid.Empty)
		{
			throw new ArgumentException("Ідентифікатор доставки Identity є обов'язковим.", nameof(deliveryId));
		}

		if (attempt < 1)
		{
			throw new ArgumentOutOfRangeException(nameof(attempt), "Номер спроби доставки Identity має бути більшим за нуль.");
		}

		_ = await serviceEventPublisher.PublishAsync(
			new IdentityEventPayload(
				eventType,
				deliveryId,
				attempt,
				payload.Clone()),
			new ServiceEventContext
			{
				Origin = "identity.event",
				CorrelationId = deliveryId.ToString("N")
			},
			cancellationToken);
	}
}
