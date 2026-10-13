using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>
/// Модель персонажа з його активним аутфітом.
/// </summary>
public sealed record CharacterWithOutfitModel : CharacterModel
{
	private CharacterWithOutfitModel(CharacterModel character, ClothingOutfitModel? outfit)
		: base(character)
	{
		Outfit = outfit;
	}

	public ClothingOutfitModel? Outfit { get; init; }

	internal static CharacterWithOutfitModel CreateFromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);

		ClothingOutfitModel? outfit = character.GetOutfit() is { } activeOutfit
			? ClothingOutfitModel.FromDomain(activeOutfit)
			: null;

		return new CharacterWithOutfitModel(FromDomain(character), outfit);
	}
}
