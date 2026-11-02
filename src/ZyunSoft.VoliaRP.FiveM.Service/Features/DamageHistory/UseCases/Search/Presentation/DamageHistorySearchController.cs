using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Search.Presentation;

[Route("damage-history")]
public sealed class DamageHistorySearchController(DamageHistorySearchUseCase useCase) : ServerControllerBase
{
	[HttpPost("search")]
	public async Task<ActionResult<IReadOnlyList<DamageEventModel>>> ExecuteAsync([FromBody] DamageHistoryQuery request, CancellationToken cancellationToken)
	{
		return Ok(await useCase.ExecuteAsync(request, cancellationToken));
	}
}
