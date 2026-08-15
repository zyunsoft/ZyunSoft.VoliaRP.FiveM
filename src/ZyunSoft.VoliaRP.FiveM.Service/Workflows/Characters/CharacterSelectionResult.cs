using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

public enum CharacterSelectionStatus
{
	Empty,
	Draft,
	Ready
}

public sealed record CharacterSelectionResult(
	CharacterSelectionStatus Status,
	Character? Character,
	CharacterDraft? Draft);
