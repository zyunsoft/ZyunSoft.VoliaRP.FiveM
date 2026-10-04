using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs;

/// <summary>
/// Зберігає та повертає варіанти зовнішності, доступні для вибору.
/// </summary>
public interface ICharacterAppearanceCatalogRepository<TDefinition>
	where TDefinition : CharacterAppearanceCatalogOptionDefinition
{
	/// <summary>
	/// Повертає сторінку доступних варіантів заданої категорії.
	/// </summary>
	Task<CatalogPage<CharacterAppearanceCatalogOption<TDefinition>>> FindAsync(
		CharacterAppearanceCatalogQuery<TDefinition> query,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Додає або оновлює варіант за парою «тип + код».
	/// </summary>
	Task SaveAsync(
		CharacterAppearanceCatalogOption<TDefinition> option,
		CancellationToken cancellationToken = default);
}
