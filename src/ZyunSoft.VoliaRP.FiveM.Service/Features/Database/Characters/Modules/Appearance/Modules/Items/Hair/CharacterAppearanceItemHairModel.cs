namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;

public sealed record CharacterAppearanceItemHairModel(
	long InstanceId,
	string CollectionCode,
	int DrawableId,
	int TextureId,
	short PrimaryColor,
	short HighlightColor)
{
	public static CharacterAppearanceItemHairModel FromDomain(CharacterAppearanceItemHair item)
	{
		return new CharacterAppearanceItemHairModel(
			item.InstanceId.Value,
			item.Definition.CollectionCode.Value,
			item.Definition.DrawableId.Value,
			item.Definition.TextureId.Value,
			item.Instance.PrimaryColor.Index,
			item.Instance.HighlightColor.Index);
	}
}
