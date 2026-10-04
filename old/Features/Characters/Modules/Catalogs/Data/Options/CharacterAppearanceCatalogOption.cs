using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;

/// <summary>
/// Доступний для вибору варіант зачіски, косметики або татуювання.
/// </summary>
public sealed record CharacterAppearanceCatalogOption<TDefinition>
	where TDefinition : CharacterAppearanceCatalogOptionDefinition
{
	/// <summary>
	/// Створює варіант каталогу зовнішності.
	/// </summary>
	public CharacterAppearanceCatalogOption(
		CharacterAppearanceCatalogType<TDefinition> type,
		string code,
		string name,
		CharacterAppearanceCollectionCode collectionCode,
		TDefinition definition,
		bool isEnabled = true)
	{
		ArgumentNullException.ThrowIfNull(type);
		ArgumentNullException.ThrowIfNull(definition);
		if (string.IsNullOrWhiteSpace(code)
			|| code.Trim().Length > 128
			|| string.IsNullOrWhiteSpace(name)
			|| name.Trim().Length > 128)
		{
			throw new CharacterAppearanceCatalogOptionInvalidException();
		}
		Type = type;
		Code = code.Trim();
		Name = name.Trim();
		CollectionCode = collectionCode;
		Definition = definition;
		IsEnabled = isEnabled;
	}

	/// <summary>
	/// Категорія варіанта.
	/// </summary>
	public CharacterAppearanceCatalogType<TDefinition> Type { get; }

	/// <summary>
	/// Стабільний код варіанта.
	/// </summary>
	public string Code { get; }

	/// <summary>
	/// Назва варіанта для відображення користувачу.
	/// </summary>
	public string Name { get; }

	/// <summary>
	/// GTA-колекція компонента.
	/// </summary>
	public CharacterAppearanceCollectionCode CollectionCode { get; }

	/// <summary>
	/// Типізовані індекси варіанта GTA.
	/// </summary>
	public TDefinition Definition { get; }

	/// <summary>
	/// Ознака доступності варіанта у каталозі.
	/// </summary>
	public bool IsEnabled { get; }
}
