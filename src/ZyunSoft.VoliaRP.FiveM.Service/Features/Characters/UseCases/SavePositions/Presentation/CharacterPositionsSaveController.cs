using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SavePositions.Presentation;

public sealed record CharacterPositionSaveEntry(Guid CharacterId, double X, double Y, double Z, double Heading, long ObservedAtUnixMilliseconds);
public sealed record CharacterPositionsSaveRequest(IReadOnlyList<CharacterPositionSaveEntry> Positions);
public sealed record CharacterPositionsSaveResponse(IReadOnlyList<Guid> UpdatedCharacterIds)
{
	public int Updated => UpdatedCharacterIds.Count;
}

/// <summary>Серверний endpoint пакетного збереження позицій активних персонажів.</summary>
[Route("characters/positions")]
public sealed class CharacterPositionsSaveController(CharacterPositionsSaveUseCase useCase) : ServerControllerBase
{
	[HttpPut]
	public async Task<ActionResult<CharacterPositionsSaveResponse>> ExecuteAsync([FromBody] CharacterPositionsSaveRequest request,
		CancellationToken cancellationToken)
	{
		if (request.Positions is null || request.Positions.Count > 4096 || request.Positions.Any(item => item is null))
		{
			return BadRequest();
		}

		CharacterPositionUpdate[] positions = [.. request.Positions.Select(item => new CharacterPositionUpdate(item.CharacterId,
			new CharacterPosition(item.X, item.Y, item.Z, item.Heading), item.ObservedAtUnixMilliseconds))];
		IReadOnlyList<Guid> updated = await useCase.ExecuteAsync(positions, cancellationToken);
		return Ok(new CharacterPositionsSaveResponse(updated));
	}
}
