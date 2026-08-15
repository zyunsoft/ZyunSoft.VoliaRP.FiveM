using System.ComponentModel.DataAnnotations;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Characters;

public sealed class CharacterOwnerRequest
{
	[Range(1, long.MaxValue)]
	public long UserId { get; init; }
}

public sealed class UpdateCharacterDraftRequest
{
	[Range(1, long.MaxValue)]
	public long UserId { get; init; }

	[Range(1, int.MaxValue)]
	public int Version { get; init; }

	[Required]
	public CharacterData? Data { get; init; }
}
