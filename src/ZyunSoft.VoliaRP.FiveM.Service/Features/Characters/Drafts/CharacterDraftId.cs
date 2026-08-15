namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;

public readonly record struct CharacterDraftId(long Value)
{
	public override string ToString()
	{
		return Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
	}
}
