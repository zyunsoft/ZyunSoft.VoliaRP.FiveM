using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data.Definition;

/// <summary>
/// Типізований ідентифікатор зони нанесення татуювання.
/// </summary>
public readonly record struct CharacterAppearanceItemTattooZoneId
{
	public const short MinValue = (short)CharacterAppearanceItemTattooZone.Torso;
	public const short MaxValue = (short)CharacterAppearanceItemTattooZone.RightLeg;

	public CharacterAppearanceItemTattooZoneId(short value)
	{
		if (!Enum.IsDefined((CharacterAppearanceItemTattooZone)value))
		{
			throw new CharacterAppearanceItemTattooValueInvalidException(nameof(CharacterAppearanceItemTattooZoneId));
		}

		Value = value;
	}

	public CharacterAppearanceItemTattooZoneId(CharacterAppearanceItemTattooZone zone)
		: this((short)zone)
	{
	}

	public short Value { get; }

	public CharacterAppearanceItemTattooZone Zone => (CharacterAppearanceItemTattooZone)Value;
}
