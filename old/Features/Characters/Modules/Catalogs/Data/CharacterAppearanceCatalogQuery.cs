using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data;

/// <summary>
/// Параметри курсорного пошуку варіантів зовнішності.
/// </summary>
public sealed record CharacterAppearanceCatalogQuery<TDefinition>
	where TDefinition : CharacterAppearanceCatalogOptionDefinition
{
	/// <summary>
	/// Створює запит до каталогу.
	/// </summary>
	public CharacterAppearanceCatalogQuery(
		CharacterAppearanceCatalogType<TDefinition> type,
		CatalogPageRequest page,
		CharacterAppearanceCollectionCode? collectionCode = null)
	{
		ArgumentNullException.ThrowIfNull(page);
		ArgumentNullException.ThrowIfNull(type);

		Type = type;
		Page = page;
		CollectionCode = collectionCode;
	}

	/// <summary>
	/// Категорія варіантів для вибірки.
	/// </summary>
	public CharacterAppearanceCatalogType<TDefinition> Type { get; }

	/// <summary>Спільні межі сторінки.</summary>
	public CatalogPageRequest Page { get; }

	/// <summary>
	/// Необов’язковий фільтр GTA-колекції.
	/// </summary>
	public CharacterAppearanceCollectionCode? CollectionCode { get; }
}
