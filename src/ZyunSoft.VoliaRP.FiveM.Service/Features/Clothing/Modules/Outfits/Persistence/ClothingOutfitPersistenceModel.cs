using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence;

/// <summary>Рядок збережених даних аутфіта.</summary>
internal sealed class ClothingOutfitPersistenceModel
{
	public Guid Id { get; init; }
	public string Name { get; init; } = string.Empty;

	internal ClothingOutfit ToDomain()
	{
		return new ClothingOutfit(Id, new ClothingOutfitName(Name));
	}

	internal static ClothingOutfitPersistenceModel FromDomain(ClothingOutfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return new ClothingOutfitPersistenceModel { Id = outfit.Id, Name = outfit.Name.Value };
	}
}
