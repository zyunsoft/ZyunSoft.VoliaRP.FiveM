using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization;

/// <summary>
/// Дані Identity flow.
/// </summary>
public sealed class IdentityFlowResponse
{
	public required Guid FlowId { get; init; }
	public Guid? ExternalUserId { get; init; }
	public required string AuthorizationUrl { get; init; }
	public required string State { get; init; }

	public static IdentityFlowResponse FromResult(IdentityFlowStartResult result)
	{
		ArgumentNullException.ThrowIfNull(result);

		return new IdentityFlowResponse
		{
			FlowId = result.FlowId,
			ExternalUserId = result.ExternalUserId,
			AuthorizationUrl = result.AuthorizationUrl,
			State = result.State
		};
	}
}
