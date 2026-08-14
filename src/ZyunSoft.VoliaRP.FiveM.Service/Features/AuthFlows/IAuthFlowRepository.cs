namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

public interface IAuthFlowRepository
{
	Task<AuthFlow> SaveAsync(AuthFlow flow, CancellationToken cancellationToken = default);

	Task<AuthFlow?> FindAsync(
		AuthFlowTarget target,
		AuthFlowId flowId,
		CancellationToken cancellationToken = default);

	Task<bool> RemoveAsync(
		AuthFlowTarget target,
		AuthFlowId flowId,
		CancellationToken cancellationToken = default);
}
