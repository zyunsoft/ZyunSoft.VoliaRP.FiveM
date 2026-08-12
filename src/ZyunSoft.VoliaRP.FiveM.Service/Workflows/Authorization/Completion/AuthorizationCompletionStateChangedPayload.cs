using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Completion;

public enum AuthorizationCompletionStatus
{
	Completed,
	Cancelled,
	Failed
}

/// <summary>
/// Результат завершення authorization flow для зовнішнього споживача.
/// Публікується лише для flow, адресованих FiveM-серверу.
/// </summary>
[ServiceEventType("authorization.state-changed")]
public sealed record AuthorizationCompletionStateChangedPayload(
	Guid FlowId,
	AuthFlowTarget Target,
	string CorrelationId,
	AuthorizationCompletionStatus Status,
	Guid? ExternalUserId,
	AuthorizationCompletionSession? Session,
	string? ErrorCode) : IServiceEventPayload;

/// <summary>
/// Мінімальні дані Identity-сесії для FiveM-сервера.
/// Це контракт service event, незалежний від DTO Identity API.
/// </summary>
public sealed record AuthorizationCompletionSession(Guid Id, string Secret);
