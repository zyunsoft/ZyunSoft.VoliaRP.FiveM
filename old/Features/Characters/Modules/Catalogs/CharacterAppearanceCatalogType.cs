using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs;

/// <summary>
/// Описує конкретний тип каталогу зовнішності.
/// </summary>
public abstract record CharacterAppearanceCatalogType<TDefinition>
	where TDefinition : CharacterAppearanceCatalogOptionDefinition
{
	/// <summary>
	/// Створює тип каталогу зовнішності.
	/// </summary>
	protected CharacterAppearanceCatalogType(short value)
	{
		if (value <= 0)
		{
			throw new CharacterAppearanceCatalogOptionInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Код типу для збереження в каталозі.
	/// </summary>
	public short Value { get; }
}
