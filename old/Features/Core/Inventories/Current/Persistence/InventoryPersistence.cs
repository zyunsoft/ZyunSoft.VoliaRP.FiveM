using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;

/// <summary>Зберігає властивості інвентаря та журналює його створення.</summary>
internal sealed class InventoryPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: PostgreSqlPersistenceBase(dataSource, transaction), IInventoryRepository
{
	private const string InsertInventorySql = """
		INSERT INTO inventories (
			owner_type,
			owner_key_primary,
			owner_key_secondary,
			type,
			maximum_item_count,
			maximum_weight_grams,
			created_at,
			updated_at
		)
		VALUES (
			@OwnerType,
			@OwnerKeyPrimary,
			@OwnerKeySecondary,
			@InventoryType,
			@MaximumItemCount,
			@MaximumWeightGrams,
			@Now,
			@Now
		)
		ON CONFLICT (owner_type, owner_key_primary, owner_key_secondary, type) DO NOTHING
		RETURNING id;
		""";

	private const string ItemContainerExistsSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventory_items
			WHERE id = @ItemId
		);
		""";

	private const string InsertOperationSql = """
		INSERT INTO inventory_operations (
			type,
			source_type,
			source_key_primary,
			source_key_secondary,
			actor_type,
			actor_key_primary,
			actor_key_secondary,
			created_at
		)
		VALUES (
			@OperationType,
			@SourceType,
			@SourceKeyPrimary,
			@SourceKeySecondary,
			@ActorType,
			@ActorKeyPrimary,
			@ActorKeySecondary,
			@Now
		)
		RETURNING id;
		""";

	private const string InsertInventoryChangeSql = """
		INSERT INTO inventory_operation_inventory_changes (
			operation_id,
			inventory_id,
			from_maximum_item_count,
			to_maximum_item_count,
			from_maximum_weight_grams,
			to_maximum_weight_grams
		)
		VALUES (
			@OperationId,
			@InventoryId,
			NULL,
			@MaximumItemCount,
			NULL,
			@MaximumWeightGrams);
		""";

	public Task CreateAsync(
		Inventory inventory,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		context.EnsureValid();
		return ExecuteInTransactionAsync(async (_, _, transactionCancellationToken) =>
		{
			await EnsureItemContainerExistsAsync(
				inventory.Address,
				transactionCancellationToken);

			DateTimeOffset now = DateTimeOffset.UtcNow;
			long? inventoryId = await QuerySingleOrDefaultAsync<long?>(
				InsertInventorySql,
				new
				{
					OwnerType = inventory.Address.OwnerType.Value,
					OwnerKeyPrimary = inventory.Address.OwnerKey.PrimaryValue,
					OwnerKeySecondary = inventory.Address.OwnerKey.SecondaryValue,
					InventoryType = inventory.Address.InventoryType.Value,
					inventory.MaximumItemCount,
					MaximumWeightGrams = inventory.MaximumWeight?.Grams,
					Now = now
				},
				transactionCancellationToken) ?? throw new InventoryAlreadyExistsException();

			var operationId = await QuerySingleAsync<long>(
				InsertOperationSql,
				new
				{
					OperationType = InventoryOperationTypeCodes.InventoryCreation,
					context.SourceType,
					SourceKeyPrimary = context.SourceKey.PrimaryValue,
					SourceKeySecondary = context.SourceKey.SecondaryValue,
					context.ActorType,
					ActorKeyPrimary = context.ActorKey.PrimaryValue,
					ActorKeySecondary = context.ActorKey.SecondaryValue,
					Now = now
				},
				transactionCancellationToken);
			_ = await ExecuteAsync(
				InsertInventoryChangeSql,
				new
				{
					OperationId = operationId,
					InventoryId = inventoryId.Value,
					inventory.MaximumItemCount,
					MaximumWeightGrams = inventory.MaximumWeight?.Grams
				},
				transactionCancellationToken);
		}, cancellationToken);
	}

	private async Task EnsureItemContainerExistsAsync(
		InventoryAddress address,
		CancellationToken cancellationToken)
	{
		if (address.OwnerType.Value != InventoryCodeValues.OwnerTypes.Item)
		{
			return;
		}

		if (!address.OwnerKey.TryGetSingleId(out var ownerItemId))
		{
			throw new InventoryItemContainerOwnerKeyInvalidException();
		}

		var itemExists = await QuerySingleAsync<bool>(
			ItemContainerExistsSql,
			new { ItemId = ownerItemId },
			cancellationToken);
		if (!itemExists)
		{
			throw new InventoryItemContainerNotFoundException();
		}
	}
}
