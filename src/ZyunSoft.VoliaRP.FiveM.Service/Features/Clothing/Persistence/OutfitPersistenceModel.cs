namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Persistence;

/// <summary>Рядок збережених даних аутфіта.</summary>
internal sealed class OutfitPersistenceModel
{
	public Guid Id { get; init; }
	public string Name { get; init; } = string.Empty;

	internal Outfit ToDomain()
	{
		return new Outfit(Id, new Data.OutfitName(Name));
	}

	internal static OutfitPersistenceModel FromDomain(Outfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return new OutfitPersistenceModel { Id = outfit.Id, Name = outfit.Name.Value };
	}
}
