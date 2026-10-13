using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

/// <summary>Зберігає звичайні предмети розширення місткості рюкзака.</summary>
public interface IBackpackExpansionItemRepository
{
	/// <summary>Відновлює предмет розширення за ідентифікатором і кількістю.</summary>
	Task<BackpackExpansionItem?> FindByIdAsync(Guid id, int quantity, CancellationToken cancellationToken = default);

	/// <summary>Повертає визначення предмета розширення за кодом.</summary>
	Task<BackpackExpansionItemDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає код предмета розширення.</summary>
	Task SaveAsync(BackpackExpansionItem item, CancellationToken cancellationToken = default);
}
