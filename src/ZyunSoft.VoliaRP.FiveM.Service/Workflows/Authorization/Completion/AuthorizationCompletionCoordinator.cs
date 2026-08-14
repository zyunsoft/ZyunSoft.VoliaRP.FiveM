using System.Collections.Concurrent;

using Microsoft.Extensions.Caching.Memory;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Completion;

/// <summary>
/// Координує одночасне завершення одного authorization flow з різних входів.
/// </summary>
public sealed class AuthorizationCompletionCoordinator(IMemoryCache memoryCache)
{
	private static readonly TimeSpan ResultLifetime = TimeSpan.FromMinutes(30);
	private readonly ConcurrentDictionary<AuthFlowId, Lazy<Task<AuthorizationCompletionResult>>> inFlight = new();

	public async Task<AuthorizationCompletionResult> ExecuteAsync(
		AuthFlowId flowId,
		Func<Task<AuthorizationCompletionResult>> operation)
	{
		ArgumentNullException.ThrowIfNull(operation);

		if (memoryCache.TryGetValue(GetResultKey(flowId), out AuthorizationCompletionResult? cachedResult)
			&& cachedResult is not null)
		{
			return cachedResult;
		}

		Lazy<Task<AuthorizationCompletionResult>> lazyOperation = inFlight.GetOrAdd(
			flowId,
			static (_, callback) => new Lazy<Task<AuthorizationCompletionResult>>(
				callback,
				LazyThreadSafetyMode.ExecutionAndPublication),
			operation);

		try
		{
			AuthorizationCompletionResult result = await lazyOperation.Value;
			_ = memoryCache.Set(GetResultKey(flowId), result, ResultLifetime);
			return result;
		}
		catch
		{
			_ = inFlight.TryRemove(new KeyValuePair<AuthFlowId, Lazy<Task<AuthorizationCompletionResult>>>(flowId, lazyOperation));
			throw;
		}
		finally
		{
			if (lazyOperation.IsValueCreated && lazyOperation.Value.IsCompletedSuccessfully)
			{
				_ = inFlight.TryRemove(new KeyValuePair<AuthFlowId, Lazy<Task<AuthorizationCompletionResult>>>(flowId, lazyOperation));
			}
		}
	}

	private static string GetResultKey(AuthFlowId flowId)
	{
		return $"authorization-completion:{flowId.Value:D}";
	}
}
