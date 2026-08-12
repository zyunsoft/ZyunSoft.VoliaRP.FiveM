using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents;

/// <summary>
/// Нормалізує подію завершення Identity-сесії для service event polling.
/// </summary>
public sealed class DispatchIdentitySessionTerminatedWorkflow(
	ServiceEventPublisher serviceEventPublisher,
	ISessionRepository sessionRepository)
{
	public async Task ExecuteAsync(
		SessionTerminatedDeliveryDto delivery,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(delivery);

		IReadOnlyList<Session> sessions = await sessionRepository.RevokeByIdentitySessionIdAsync(
			delivery.SessionId,
			cancellationToken);

		foreach (Session session in sessions)
		{
			_ = await serviceEventPublisher.PublishAsync(
				new IdentitySessionTerminatedPayload(delivery.DeliveryId, session.Id, session.Target),
				new ServiceEventContext
				{
					Origin = "identity.session",
					CorrelationId = delivery.SessionId.ToString("N")
				},
				cancellationToken);
		}
	}
}
