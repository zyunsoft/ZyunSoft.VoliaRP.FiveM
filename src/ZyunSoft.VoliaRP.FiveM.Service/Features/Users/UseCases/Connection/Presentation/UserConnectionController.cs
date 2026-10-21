using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Presentation;

/// <summary>
/// Підключає користувача до FiveM сервера.
/// </summary>
[Route("users/connection")]
public sealed class UserConnectionController(
	UserConnectionUseCase userConnectionUseCase,
	TimeProvider timeProvider,
	InventoryItemModelFactory inventoryItemModelFactory) : ServerControllerBase
{
	/// <summary>
	/// Знаходить або створює користувача за зовнішніми ідентифікаторами.
	/// </summary>
	[HttpPost]
	public async Task<ActionResult<UserWithCharactersModel>> ConnectAsync(
		[FromBody] UserConnectionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		User user = await userConnectionUseCase.ExecuteAsync(
			request.FiveM,
			request.License,
			request.Discord,
			cancellationToken);

		return Ok(UserWithCharactersModel.CreateFromDomain(
			user,
			timeProvider.GetUtcNow(),
			inventoryItemModelFactory));
	}
}
