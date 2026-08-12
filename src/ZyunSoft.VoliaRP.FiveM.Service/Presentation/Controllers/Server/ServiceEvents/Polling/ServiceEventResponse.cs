using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.ServiceEvents.Polling;

/// <summary>
/// Подія, що повертається FiveM серверу через API.
/// </summary>
public sealed class ServiceEventResponse
{
	public required Guid Id { get; init; }

	public required long Sequence { get; init; }

	public required string Type { get; init; }

	public required object Payload { get; init; }

	public ServiceEventContext? Context { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset? LeaseUntil { get; init; }

	public required int AttemptCount { get; init; }

	public static ServiceEventResponse FromDomain(ServiceEvent serviceEvent)
	{
		ArgumentNullException.ThrowIfNull(serviceEvent);

		return new ServiceEventResponse
		{
			Id = serviceEvent.Id,
			Sequence = serviceEvent.Sequence,
			Type = serviceEvent.Type,
			Payload = serviceEvent.Payload,
			Context = serviceEvent.Context,
			CreatedAt = serviceEvent.CreatedAt,
			LeaseUntil = serviceEvent.LeaseUntil,
			AttemptCount = serviceEvent.AttemptCount
		};
	}
}
