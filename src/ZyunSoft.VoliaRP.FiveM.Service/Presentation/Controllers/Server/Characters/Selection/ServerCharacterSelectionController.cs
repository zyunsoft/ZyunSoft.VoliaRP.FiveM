using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Characters.Selection;

[Route("api/server/characters/selection")]
public sealed class ServerCharacterSelectionController(
	GetCharacterSelectionWorkflow workflow) : ServerControllerBase
{
	[HttpGet]
	public async Task<ActionResult<CharacterSelectionResponse>> GetAsync(
		[FromQuery] CharacterOwnerRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		CharacterSelectionResult result = await workflow.ExecuteAsync(new UserId(request.UserId), cancellationToken);
		return Ok(CharacterSelectionResponse.FromResult(result));
	}
}
