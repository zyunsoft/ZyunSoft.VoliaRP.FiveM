namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;

public sealed record CharacterAppearanceItemTattooModel(
	long InstanceId,
	string CollectionCode,
	short Zone,
	int OverlayId,
	short Color,
	double Opacity)
{
	public static CharacterAppearanceItemTattooModel FromDomain(CharacterAppearanceItemTattoo item)
	{
		return new CharacterAppearanceItemTattooModel(
			item.InstanceId.Value,
			item.Definition.CollectionCode.Value,
			item.Definition.Zone.Value,
			item.Definition.OverlayId.Value,
			item.Instance.Color.Index,
			item.Instance.Opacity.Value);
	}
}
