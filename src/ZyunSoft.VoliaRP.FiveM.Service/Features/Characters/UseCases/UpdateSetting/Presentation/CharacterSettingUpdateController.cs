using System.Text.Json;

using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdateSetting.Presentation;

/// <summary>
/// Зберігає один параметр налаштувань персонажа.
/// </summary>
[Route("settings/{settingName}")]
public sealed class CharacterSettingUpdateController(
	IUserRepository userRepository,
	UpdateSettingUseCase useCase) : CharacterControllerBase(userRepository)
{
	[HttpPut]
	public async Task<ActionResult<Dictionary<string, JsonElement>>> UpdateAsync(
		[FromRoute] Guid userId,
		[FromRoute] Guid characterId,
		[FromRoute] SettingName settingName,
		[FromBody] SettingValueRequest request,
		CancellationToken cancellationToken)
	{
		Character character = await ResolveCharacterAsync(userId, characterId, cancellationToken);
		Dictionary<string, JsonElement>? settings = await useCase.ExecuteAsync(
			character,
			settingName,
			request.Value,
			cancellationToken);

		return settings is null ? NotFound() : Ok(settings);
	}
}
