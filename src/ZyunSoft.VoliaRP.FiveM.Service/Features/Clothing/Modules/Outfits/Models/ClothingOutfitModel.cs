using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Models;

/// <summary>
/// Активний аутфіт персонажа у відповіді сервісу.
/// </summary>
public sealed record ClothingOutfitModel
{
	public Guid Id { get; init; }

	public string Name { get; init; } = string.Empty;

	public string? MaskCode { get; init; }

	public string? UpperBodyCode { get; init; }

	public string? TrousersCode { get; init; }

	public string? BackpackCode { get; init; }

	public string? FootwearCode { get; init; }

	public string? NeckAccessoryCode { get; init; }

	public string? UndershirtCode { get; init; }

	public string? BodyArmorCode { get; init; }

	public string? DecalCode { get; init; }

	public string? TopCode { get; init; }

	public string? HatCode { get; init; }

	public string? GlassesCode { get; init; }

	public string? EarringsCode { get; init; }

	public string? WatchCode { get; init; }

	public string? BraceletCode { get; init; }

	internal static ClothingOutfitModel FromDomain(ClothingOutfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);

		return new ClothingOutfitModel
		{
			Id = outfit.Id,
			Name = outfit.Name.Value,
			MaskCode = GetItemCode(outfit, ClothingType.Mask),
			UpperBodyCode = GetItemCode(outfit, ClothingType.UpperBody),
			TrousersCode = GetItemCode(outfit, ClothingType.Trousers),
			BackpackCode = GetItemCode(outfit, ClothingType.Backpack),
			FootwearCode = GetItemCode(outfit, ClothingType.Footwear),
			NeckAccessoryCode = GetItemCode(outfit, ClothingType.NeckAccessory),
			UndershirtCode = GetItemCode(outfit, ClothingType.Undershirt),
			BodyArmorCode = GetItemCode(outfit, ClothingType.BodyArmor),
			DecalCode = GetItemCode(outfit, ClothingType.Decal),
			TopCode = GetItemCode(outfit, ClothingType.Top),
			HatCode = GetItemCode(outfit, ClothingType.Hat),
			GlassesCode = GetItemCode(outfit, ClothingType.Glasses),
			EarringsCode = GetItemCode(outfit, ClothingType.Earrings),
			WatchCode = GetItemCode(outfit, ClothingType.Watch),
			BraceletCode = GetItemCode(outfit, ClothingType.Bracelet)
		};
	}

	private static string? GetItemCode(ClothingOutfit outfit, ClothingType type)
	{
		return outfit.GetItem(type)?.Code.Value;
	}
}
