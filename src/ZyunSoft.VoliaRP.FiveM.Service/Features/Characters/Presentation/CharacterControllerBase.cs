using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;

/// <summary>
/// Базовий контролер API персонажів гравця.
/// </summary>
[Route("characters")]
public abstract class CharacterControllerBase(IUserRepository userRepository)
	: PlayerControllerBase(userRepository);
