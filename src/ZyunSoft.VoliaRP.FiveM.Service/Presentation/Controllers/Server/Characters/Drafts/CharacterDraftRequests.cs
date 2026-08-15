using System.ComponentModel.DataAnnotations;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Characters.Drafts;

public sealed class StartCharacterDraftRequest
{
	[Range(1, long.MaxValue)]
	public long UserId { get; init; }

	[EnumDataType(typeof(CharacterModelGender))]
	public CharacterModelGender Gender { get; init; }
}
