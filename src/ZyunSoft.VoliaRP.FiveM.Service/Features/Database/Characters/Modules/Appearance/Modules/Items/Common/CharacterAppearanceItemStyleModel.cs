using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

public sealed record CharacterAppearanceItemStyleModel(
	long InstanceId,
	string CollectionCode,
	int StyleId,
	short Color,
	double Opacity)
{
	public static CharacterAppearanceItemStyleModel FromDomain(CharacterAppearanceItemBeard item)
	{
		return Create(item.InstanceId.Value, item.Definition.CollectionCode.Value, item.Definition.StyleId.Value, item.Instance.Color.Index, item.Instance.Opacity.Value);
	}

	public static CharacterAppearanceItemStyleModel FromDomain(CharacterAppearanceItemBlush item)
	{
		return Create(item.InstanceId.Value, item.Definition.CollectionCode.Value, item.Definition.StyleId.Value, item.Instance.Color.Index, item.Instance.Opacity.Value);
	}

	public static CharacterAppearanceItemStyleModel FromDomain(CharacterAppearanceItemEyebrow item)
	{
		return Create(item.InstanceId.Value, item.Definition.CollectionCode.Value, item.Definition.StyleId.Value, item.Instance.Color.Index, item.Instance.Opacity.Value);
	}

	public static CharacterAppearanceItemStyleModel FromDomain(CharacterAppearanceItemLipstick item)
	{
		return Create(item.InstanceId.Value, item.Definition.CollectionCode.Value, item.Definition.StyleId.Value, item.Instance.Color.Index, item.Instance.Opacity.Value);
	}

	public static CharacterAppearanceItemStyleModel FromDomain(CharacterAppearanceItemMakeup item)
	{
		return Create(item.InstanceId.Value, item.Definition.CollectionCode.Value, item.Definition.StyleId.Value, item.Instance.Color.Index, item.Instance.Opacity.Value);
	}

	private static CharacterAppearanceItemStyleModel Create(
		long instanceId,
		string collectionCode,
		int styleId,
		short color,
		double opacity)
	{
		return new CharacterAppearanceItemStyleModel(
			instanceId,
			collectionCode,
			styleId,
			color,
			opacity);
	}
}
