namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

internal interface IInventoryItemModelMapper
{
	Type ItemType { get; }

	Type ModelType { get; }

	string Discriminator { get; }

	InventoryItemModel Map(InventoryItem item, InventoryItemModelFactory factory);
}

internal sealed class InventoryItemModelMapper<TItem, TModel>(
	string discriminator,
	Func<TItem, InventoryItemModelFactory, TModel> map) : IInventoryItemModelMapper
	where TItem : InventoryItem
	where TModel : InventoryItemModel
{
	public Type ItemType => typeof(TItem);

	public Type ModelType => typeof(TModel);

	public string Discriminator { get; } = discriminator;

	public InventoryItemModel Map(InventoryItem item, InventoryItemModelFactory factory)
	{
		return map((TItem)item, factory);
	}
}
