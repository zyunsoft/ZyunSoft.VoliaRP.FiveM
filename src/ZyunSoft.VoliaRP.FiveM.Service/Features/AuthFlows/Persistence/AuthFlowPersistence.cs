namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows.Persistence;

/// <summary>Repository authorization flows поверх AuthFlowCache.</summary>
internal sealed class AuthFlowPersistence(AuthFlowCache cache) : IAuthFlowRepository
{
	public Task<AuthFlow> SaveAsync(AuthFlow flow, CancellationToken cancellationToken = default)
	{
		return cache.SaveAsync(flow, cancellationToken);
	}

	public Task<AuthFlow?> FindAsync(AuthFlowTarget target, AuthFlowId flowId, CancellationToken cancellationToken = default)
	{
		return cache.FindAsync(target, flowId, cancellationToken);
	}

	public Task<bool> RemoveAsync(AuthFlowTarget target, AuthFlowId flowId, CancellationToken cancellationToken = default)
	{
		return cache.RemoveAsync(target, flowId, cancellationToken);
	}
}
