using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Спільні правила предмета з каталогу. Екземпляри предметів посилаються на шаблон за кодом.
/// </summary>
public sealed class InventoryItemTemplate
{
	/// <summary>Створює шаблон із кодом, вагою одиниці та лімітом стека.</summary>
	public InventoryItemTemplate(CatalogCode code, InventoryWeight weight, int maximumStackSize)
	{
		ArgumentNullException.ThrowIfNull(code);
		if (maximumStackSize <= 0)
		{
			throw new InventoryItemMaximumStackSizeInvalidException();
		}

		Code = code;
		Weight = weight;
		MaximumStackSize = maximumStackSize;
	}

	/// <summary>Глобально унікальний код шаблону.</summary>
	public CatalogCode Code { get; }

	/// <summary>Вага одного предмета.</summary>
	public InventoryWeight Weight { get; }

	/// <summary>Максимальна кількість однакових предметів у стеку.</summary>
	public int MaximumStackSize { get; }
}
