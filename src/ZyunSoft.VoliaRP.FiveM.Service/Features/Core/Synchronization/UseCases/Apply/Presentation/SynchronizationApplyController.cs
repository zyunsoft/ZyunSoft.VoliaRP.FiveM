using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Apply.Presentation;

public sealed record SynchronizationApplyRequest(IReadOnlyList<SynchronizationEntry> Changes);
public sealed record SynchronizationApplyResponse(IReadOnlyList<SynchronizationReceipt> Acknowledged);
[Route("synchronization")]
public sealed class SynchronizationApplyController(SynchronizationApplyUseCase useCase) : ServerControllerBase
{
	[RequestSizeLimit(16777216)]
	[HttpPut]
	public async Task<ActionResult<SynchronizationApplyResponse>> ExecuteAsync([FromBody] SynchronizationApplyRequest request, CancellationToken cancellationToken)
	{
		if (request.Changes is null)
		{
			return BadRequest();
		}

		return Ok(new SynchronizationApplyResponse(await useCase.ExecuteAsync(request.Changes, cancellationToken)));
	}
}
