using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Characters.Drafts;

[Route("api/server/characters/draft")]
public sealed class ServerCharacterDraftsController(
	StartCharacterDraftWorkflow startWorkflow,
	UpdateCharacterDraftWorkflow updateWorkflow,
	FinalizeCharacterDraftWorkflow finalizeWorkflow,
	RestartCharacterDraftWorkflow restartWorkflow) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<CharacterDraftResponse>> StartAsync(
		[FromBody] StartCharacterDraftRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		CharacterDraft draft = await startWorkflow.ExecuteAsync(new UserId(request.UserId), request.Gender, cancellationToken);
		return Ok(CharacterDraftResponse.FromDomain(draft));
	}

	[HttpPost("restart")]
	public async Task<IActionResult> RestartAsync([FromBody] CharacterOwnerRequest request, CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		try
		{
			await restartWorkflow.ExecuteAsync(new UserId(request.UserId), cancellationToken);
			return NoContent();
		}
		catch (CharacterDraftRestartNotAllowedException)
		{
			return Conflict(new ProblemDetails { Title = "Підтвердженого персонажа не можна скинути." });
		}
		catch (CharacterDraftConcurrencyException)
		{
			return Conflict(new ProblemDetails { Title = "Налаштування персонажа вже змінюється." });
		}
	}

	[HttpPut("{draftId:long}")]
	public async Task<ActionResult<CharacterDraftResponse>> UpdateAsync(
		long draftId,
		[FromBody] UpdateCharacterDraftRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		try
		{
			CharacterDraft draft = await updateWorkflow.ExecuteAsync(
				new UserId(request.UserId),
				new CharacterDraftId(draftId),
				request.Version,
				request.Data ?? throw new CharacterDataRequiredException(),
				cancellationToken);
			return Ok(CharacterDraftResponse.FromDomain(draft));
		}
		catch (CharacterDraftNotFoundException)
		{
			return NotFound();
		}
		catch (CharacterDraftOwnerMismatchException)
		{
			return Forbid();
		}
		catch (CharacterDraftConcurrencyException)
		{
			return Conflict(new ProblemDetails { Title = "Драфт вже оновлено іншою операцією." });
		}
		catch (CharacterDraftProtectedDataChangedException)
		{
			return BadRequest(new ProblemDetails { Title = "Власника, статус або модель не можна змінювати через редактор." });
		}
		catch (CharacterEyeColorInvalidException)
		{
			return BadRequest(new ProblemDetails { Title = "Для нового персонажа доступні лише природні кольори очей." });
		}
		catch (CharacterHairInvalidException)
		{
			return BadRequest(new ProblemDetails { Title = "Обраний варіант волосся, брів або бороди більше недоступний." });
		}
		catch (CharacterFemaleBeardNotAllowedException)
		{
			return BadRequest(new ProblemDetails { Title = "Борода доступна лише чоловічому персонажу." });
		}
		catch (CharacterSurnameOriginInvalidException)
		{
			return BadRequest(new ProblemDetails { Title = "Прізвище нового персонажа має бути вказане коректно." });
		}
	}

	[HttpPost("{draftId:long}/finalize")]
	public async Task<ActionResult<CharacterResponse>> FinalizeAsync(
		long draftId,
		[FromBody] CharacterOwnerRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		try
		{
			Character character = await finalizeWorkflow.ExecuteAsync(
				new UserId(request.UserId),
				new CharacterDraftId(draftId),
				cancellationToken);
			return Ok(CharacterResponse.FromDomain(character));
		}
		catch (CharacterDraftNotFoundException)
		{
			return NotFound();
		}
		catch (CharacterDraftOwnerMismatchException)
		{
			return Forbid();
		}
		catch (CharacterEyeColorInvalidException)
		{
			return BadRequest(new ProblemDetails { Title = "Для нового персонажа доступні лише природні кольори очей." });
		}
		catch (CharacterHairInvalidException)
		{
			return BadRequest(new ProblemDetails { Title = "Обраний варіант волосся, брів або бороди більше недоступний." });
		}
		catch (CharacterFemaleBeardNotAllowedException)
		{
			return BadRequest(new ProblemDetails { Title = "Борода доступна лише чоловічому персонажу." });
		}
		catch (CharacterSurnameOriginInvalidException)
		{
			return BadRequest(new ProblemDetails { Title = "Прізвище нового персонажа має бути вказане коректно." });
		}
	}
}
