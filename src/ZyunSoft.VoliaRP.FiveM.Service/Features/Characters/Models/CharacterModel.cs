using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>
/// Модель персонажа для збереження та відповіді сервісу.
/// </summary>
public record CharacterModel : CharacterAppearanceModel
{
	public Guid Id { get; init; }
	public double HealthPercent { get; init; } = 100;
	public long StateObservedAt { get; init; }
	public long PositionObservedAt { get; init; }
	public bool IsKnocked { get; init; }
	public JsonElement? InjuryState { get; init; }
	[JsonIgnore] public string? InjuryStateJson { get; set; }
	public string FirstName { get; init; } = string.Empty;
	public string LastName { get; init; } = string.Empty;
	public DateOnly DateOfBirth { get; init; }
	public short Gender { get; init; }
	public short Status { get; init; }
	public int? EquippedItemReturnSlot { get; init; }
	public double PositionX { get; init; }
	public double PositionY { get; init; }
	public double PositionZ { get; init; }
	public double PositionHeading { get; init; }
	/// <summary>Незмінна стартова позиція; старі персонажі були створені у Default.</summary>
	public CharacterPosition CreationPosition => Settings.TryGetValue(Character.CreationPositionSettingName, out JsonElement origin)
		? origin.Deserialize<CharacterPosition>() : CharacterPosition.Default;
	public DateTimeOffset CreatedAt { get; init; }
	public DateTimeOffset UpdatedAt { get; init; }
	public Dictionary<string, JsonElement> Settings { get; set; } = new(StringComparer.Ordinal);

	[JsonIgnore]
	public string? SettingsJson { get; set; }

	internal Character ToDomain()
	{
		CharacterAppearances appearances = ToAppearances();

		return Character.Restore(
			Id,
			0,
			EquippedItemReturnSlot,
			new CharacterName(FirstName, LastName),
			CharacterDateOfBirth.Restore(DateOfBirth),
			(CharacterGender)Gender,
			(CharacterStatus)Status,
			new CharacterPosition(PositionX, PositionY, PositionZ, PositionHeading),
			appearances,
			Settings,
			CreatedAt,
			UpdatedAt, new CharacterVitalState(HealthPercent, InjuryStateJson is null ? InjuryState : JsonSerializer.Deserialize<JsonElement>(InjuryStateJson)), StateObservedAt, PositionObservedAt);
	}

	internal static CharacterModel FromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);
		return new CharacterModel
		{
			Id = character.Id,
			PositionObservedAt = character.PositionObservedAt,
			HealthPercent = character.VitalState.HealthPercent,
			InjuryState = character.VitalState.InjuryState,
			IsKnocked = character.VitalState.IsKnocked,
			StateObservedAt = character.StateObservedAt,
			FirstName = character.Name.FirstName,
			LastName = character.Name.LastName,
			DateOfBirth = character.DateOfBirth.Value,
			Gender = (short)character.Gender,
			Status = (short)character.Status,
			EquippedItemReturnSlot = character.EquippedItemReturnSlot,
			PositionX = character.Position.X,
			PositionY = character.Position.Y,
			PositionZ = character.Position.Z,
			PositionHeading = character.Position.Heading,
			AppearanceHeadShapeFirstId = character.Appearances.HeadShapeFirstId.Value,
			AppearanceHeadShapeSecondId = character.Appearances.HeadShapeSecondId.Value,
			AppearanceHeadShapeThirdId = character.Appearances.HeadShapeThirdId.Value,
			AppearanceHeadSkinFirstId = character.Appearances.HeadSkinFirstId.Value,
			AppearanceHeadSkinSecondId = character.Appearances.HeadSkinSecondId.Value,
			AppearanceHeadSkinThirdId = character.Appearances.HeadSkinThirdId.Value,
			AppearanceHeadShapeMix = character.Appearances.HeadShapeMix.Value,
			AppearanceHeadSkinMix = character.Appearances.HeadSkinMix.Value,
			AppearanceHeadThirdMix = character.Appearances.HeadThirdMix.Value,
			AppearanceNoseWidth = character.Appearances.NoseWidth.Value,
			AppearanceNosePeakHeight = character.Appearances.NosePeakHeight.Value,
			AppearanceNosePeakLength = character.Appearances.NosePeakLength.Value,
			AppearanceNoseBoneHeight = character.Appearances.NoseBoneHeight.Value,
			AppearanceNosePeakLowering = character.Appearances.NosePeakLowering.Value,
			AppearanceNoseBoneTwist = character.Appearances.NoseBoneTwist.Value,
			AppearanceEyebrowHeight = character.Appearances.EyebrowHeight.Value,
			AppearanceEyebrowDepth = character.Appearances.EyebrowDepth.Value,
			AppearanceCheekboneHeight = character.Appearances.CheekboneHeight.Value,
			AppearanceCheekboneWidth = character.Appearances.CheekboneWidth.Value,
			AppearanceCheeksWidth = character.Appearances.CheeksWidth.Value,
			AppearanceEyes = character.Appearances.Eyes.Value,
			AppearanceLips = character.Appearances.Lips.Value,
			AppearanceJawWidth = character.Appearances.JawWidth.Value,
			AppearanceJawHeight = character.Appearances.JawHeight.Value,
			AppearanceChinLength = character.Appearances.ChinLength.Value,
			AppearanceChinPosition = character.Appearances.ChinPosition.Value,
			AppearanceChinWidth = character.Appearances.ChinWidth.Value,
			AppearanceChinShape = character.Appearances.ChinShape.Value,
			AppearanceNeckThickness = character.Appearances.NeckThickness.Value,
			AppearanceEyeColorCode = character.Appearances.EyeColor.Value,
			AppearanceHairCode = character.Appearances.Hair.Code.Value,
			AppearanceHairPrimaryColorCode = character.Appearances.Hair.PrimaryColor.Value,
			AppearanceHairHighlightColorCode = character.Appearances.Hair.HighlightColor.Value,
			AppearanceBeardCode = character.Appearances.Beard?.Code.Value,
			AppearanceBeardColorCode = character.Appearances.Beard?.PrimaryColor.Value,
			AppearanceBeardSecondaryColorCode = character.Appearances.Beard?.SecondaryColor.Value,
			AppearanceBeardOpacity = character.Appearances.Beard?.Opacity,
			AppearanceEyebrowsCode = character.Appearances.Eyebrows?.Code.Value,
			AppearanceEyebrowsColorCode = character.Appearances.Eyebrows?.PrimaryColor.Value,
			AppearanceEyebrowsSecondaryColorCode = character.Appearances.Eyebrows?.SecondaryColor.Value,
			AppearanceEyebrowsOpacity = character.Appearances.Eyebrows?.Opacity,
			AppearanceMakeupCode = character.Appearances.Makeup?.Code.Value,
			AppearanceMakeupColorCode = character.Appearances.Makeup?.PrimaryColor.Value,
			AppearanceMakeupSecondaryColorCode = character.Appearances.Makeup?.SecondaryColor.Value,
			AppearanceMakeupOpacity = character.Appearances.Makeup?.Opacity,
			AppearanceBlushCode = character.Appearances.Blush?.Code.Value,
			AppearanceBlushColorCode = character.Appearances.Blush?.PrimaryColor.Value,
			AppearanceBlushSecondaryColorCode = character.Appearances.Blush?.SecondaryColor.Value,
			AppearanceBlushOpacity = character.Appearances.Blush?.Opacity,
			AppearanceLipstickCode = character.Appearances.Lipstick?.Code.Value,
			AppearanceLipstickColorCode = character.Appearances.Lipstick?.PrimaryColor.Value,
			AppearanceLipstickSecondaryColorCode = character.Appearances.Lipstick?.SecondaryColor.Value,
			AppearanceLipstickOpacity = character.Appearances.Lipstick?.Opacity,
			AppearanceSkinAgeingCode = character.Appearances.SkinAgeing?.Code.Value,
			AppearanceSkinAgeingOpacity = character.Appearances.SkinAgeing?.Opacity,
			AppearanceSkinBlemishCode = character.Appearances.SkinBlemish?.Code.Value,
			AppearanceSkinBlemishOpacity = character.Appearances.SkinBlemish?.Opacity,
			AppearanceSkinBodyBlemishCode = character.Appearances.SkinBodyBlemish?.Code.Value,
			AppearanceSkinBodyBlemishOpacity = character.Appearances.SkinBodyBlemish?.Opacity,
			AppearanceSkinAddBodyBlemishesCode = character.Appearances.SkinAddBodyBlemishes?.Code.Value,
			AppearanceSkinAddBodyBlemishesOpacity = character.Appearances.SkinAddBodyBlemishes?.Opacity,
			AppearanceSkinComplexionCode = character.Appearances.SkinComplexion?.Code.Value,
			AppearanceSkinComplexionOpacity = character.Appearances.SkinComplexion?.Opacity,
			AppearanceSkinSunDamageCode = character.Appearances.SkinSunDamage?.Code.Value,
			AppearanceSkinSunDamageOpacity = character.Appearances.SkinSunDamage?.Opacity,
			AppearanceSkinMoleCode = character.Appearances.SkinMole?.Code.Value,
			AppearanceSkinMoleOpacity = character.Appearances.SkinMole?.Opacity,
			AppearanceChestHairCode = character.Appearances.ChestHair?.Code.Value,
			AppearanceChestHairColorCode = character.Appearances.ChestHair?.PrimaryColor.Value,
			AppearanceChestHairSecondaryColorCode = character.Appearances.ChestHair?.SecondaryColor.Value,
			AppearanceChestHairOpacity = character.Appearances.ChestHair?.Opacity,
			AppearanceTattooCodes = [.. character.Appearances.Tattoos.Select(static code => code.Value)],
			Settings = character.Settings,
			CreatedAt = character.CreatedAt,
			UpdatedAt = character.UpdatedAt
		};
	}

	internal static CharacterModel FromDomain(Character character, DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(character);

		var eyeColorCode = character.GetLens() is { } lens && !lens.IsExpired(now)
			? lens.EyeColor.Value
			: character.Appearances.EyeColor.Value;

		return FromDomain(character) with
		{
			AppearanceEyeColorCode = eyeColorCode
		};
	}
}
