using System.Text.Json;

using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.UpdateSetting.Presentation;

/// <summary>
/// Зберігає один параметр налаштувань користувача.
/// </summary>
[Route("settings/{settingName}")]
public sealed class UpdateSettingController(
	IUserRepository userRepository,
	UpdateSettingUseCase useCase) : UserControllerBase(userRepository)
{
	[HttpPut]
	public async Task<ActionResult<Dictionary<string, JsonElement>>> UpdateAsync(
		[FromRoute] Guid userId,
		[FromRoute] SettingName settingName,
		[FromBody] SettingValueRequest request,
		CancellationToken cancellationToken)
	{
		User user = await ResolveUserAsync(userId, cancellationToken);

		Dictionary<string, JsonElement>? settings = await useCase.ExecuteAsync(
			user,
			settingName,
			request.Value,
			request.ExpectedValue,
			cancellationToken);

		return settings is null ? NotFound() : Ok(settings);
	}
}
