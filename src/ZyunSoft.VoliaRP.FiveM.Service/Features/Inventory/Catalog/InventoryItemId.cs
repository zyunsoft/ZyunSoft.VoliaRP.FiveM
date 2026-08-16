using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

public readonly record struct InventoryItemId
{
	public InventoryItemId(string value)
	{
		var normalized = value?.Trim().ToLowerInvariant() ?? string.Empty;
		if (normalized.Length is < 3 or > 128)
		{
			throw new InventoryItemIdInvalidException();
		}

		Value = normalized;
	}

	public string Value { get; }
}

public sealed class InventoryItemIdInvalidException : DomainException;
