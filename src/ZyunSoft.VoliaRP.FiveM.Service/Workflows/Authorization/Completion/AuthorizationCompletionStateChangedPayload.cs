using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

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
	AuthFlowId FlowId,
	AuthFlowTarget Target,
	CorrelationId CorrelationId,
	AuthorizationCompletionStatus Status,
	IdentityUserId? IdentityUserId,
	UserId? UserId,
	AuthorizationCompletionSession? Session,
	string? ErrorCode) : IServiceEventPayload;

/// <summary>
/// Мінімальні дані Identity-сесії для FiveM-сервера.
/// Це контракт service event, незалежний від DTO Identity API.
/// </summary>
public sealed record AuthorizationCompletionSession(SessionId Id, string Secret);
