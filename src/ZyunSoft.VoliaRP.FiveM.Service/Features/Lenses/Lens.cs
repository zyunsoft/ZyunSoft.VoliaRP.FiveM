using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses;

/// <summary>Предмет лінзи, що змінює ефективний колір очей персонажа.</summary>
public sealed class Lens : InventoryItem
{
	private readonly InventoryItemTemplate inventoryTemplate;

	/// <summary>Створює лінзу з каталожного визначення.</summary>
	public Lens(LensDefinition definition, DateTimeOffset expiresAt)
		: this(Guid.NewGuid(), definition, expiresAt)
	{
	}

	/// <summary>Відновлює лінзу збереженого предмета.</summary>
	internal Lens(
		Guid id,
		LensDefinition definition,
		DateTimeOffset expiresAt,
		int quantity = 1)
		: base(
			id,
			(definition ?? throw new ArgumentNullException(nameof(definition))).InventoryTemplate,
			quantity)
	{
		inventoryTemplate = definition.InventoryTemplate;
		EyeColor = definition.EyeColor;
		ExpiresAt = expiresAt;
	}

	/// <summary>Код визначення лінзи.</summary>
	public CatalogCode Code => inventoryTemplate.Code;

	/// <summary>Колір очей, який надає лінза.</summary>
	public EyeColorCode EyeColor { get; }

	/// <summary>Момент завершення дії, визначений під час придбання лінзи.</summary>
	public DateTimeOffset ExpiresAt { get; }

	/// <summary>Чи завершилася дія лінзи на заданий момент.</summary>
	public bool IsExpired(DateTimeOffset now)
	{
		return now >= ExpiresAt;
	}

	/// <inheritdoc />
	protected override InventoryWeight CalculateWeight(int quantity)
	{
		return inventoryTemplate.Weight * quantity;
	}
}
