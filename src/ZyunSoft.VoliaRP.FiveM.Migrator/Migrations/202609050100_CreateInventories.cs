using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює шаблони та екземпляри універсальних інвентарів.
/// </summary>
[Migration(202609050100)]
public sealed class CreateInventoriesMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		CreateInventoryTemplates();
		CreateInventories();
		CreateInventoryItemDefinitions();
		CreateInventoryOperations();
		CreateInventoryItemInstances();
		CreateInventoryContents();
		CreateInventoryOperationEntries();
		CreateInventoryItemTransfers();
		CreateInventoryForeignKeys();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(InventoryTableNames.InventoryItemTransfers);
		DeleteTableIfExists(InventoryTableNames.InventoryOperationEntries);
		DeleteTableIfExists(InventoryTableNames.InventoryContents);
		DeleteTableIfExists(InventoryTableNames.InventoryItemInstances);
		DeleteTableIfExists(InventoryTableNames.InventoryOperations);
		DeleteTableIfExists(InventoryTableNames.InventoryItemDefinitions);
		DeleteTableIfExists(InventoryTableNames.Inventories);
		DeleteTableIfExists(InventoryTableNames.InventoryTemplates);
	}

	private void CreateInventoryTemplates()
	{
		if (Schema.Table(InventoryTableNames.InventoryTemplates).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryTemplates)
			.WithColumn("owner_type").AsInt16().NotNullable()
			.WithColumn("type").AsCustom("smallint CHECK (type > 0)").NotNullable()
			.WithColumn("slot_count")
				.AsCustom("integer CHECK (slot_count IS NULL OR slot_count > 0)")
				.Nullable()
			.WithColumn("max_weight_grams")
				.AsCustom("integer CHECK (max_weight_grams IS NULL OR max_weight_grams >= 0)")
				.Nullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_inventory_templates")
			.OnTable(InventoryTableNames.InventoryTemplates)
			.Columns("owner_type", "type");
	}

	private void CreateInventories()
	{
		if (Schema.Table(InventoryTableNames.Inventories).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.Inventories)
			.WithColumn("owner_type").AsInt16().NotNullable()
			.WithColumn("owner_id").AsInt64().NotNullable()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("current_weight_grams")
				.AsCustom("bigint CHECK (current_weight_grams >= 0)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_inventories")
			.OnTable(InventoryTableNames.Inventories)
			.Columns("owner_type", "owner_id", "type");

		_ = Create.Index("ix_inventories_template")
			.OnTable(InventoryTableNames.Inventories)
			.OnColumn("owner_type").Ascending()
			.OnColumn("type").Ascending();
	}

	private void CreateInventoryItemDefinitions()
	{
		if (Schema.Table(InventoryTableNames.InventoryItemDefinitions).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryItemDefinitions)
			.WithColumn("id").AsInt64().NotNullable().PrimaryKey().Identity()
			.WithColumn("type").AsCustom("smallint CHECK (type > 0)").NotNullable()
			.WithColumn("unit_weight_grams")
				.AsCustom("bigint CHECK (unit_weight_grams >= 0)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("is_stackable").AsBoolean().NotNullable()
				.WithDefaultValue(false)
			.WithColumn("max_stack_quantity")
				.AsCustom("bigint CHECK (max_stack_quantity > 0)")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_item_definitions_type")
			.OnTable(InventoryTableNames.InventoryItemDefinitions)
			.OnColumn("type").Ascending();
	}

	private void CreateInventoryItemInstances()
	{
		if (Schema.Table(InventoryTableNames.InventoryItemInstances).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryItemInstances)
			.WithColumn("id").AsInt64().NotNullable().PrimaryKey().Identity()
			.WithColumn("definition_id").AsInt64().NotNullable()
			.WithColumn("quantity")
				.AsCustom("bigint CHECK (quantity >= 0)")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("created_by_operation_id").AsGuid().NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_item_instances_definition")
			.OnTable(InventoryTableNames.InventoryItemInstances)
			.OnColumn("definition_id").Ascending();

		_ = Create.Index("ix_inventory_item_instances_created_by_operation")
			.OnTable(InventoryTableNames.InventoryItemInstances)
			.OnColumn("created_by_operation_id").Ascending();
	}

	private void CreateInventoryOperations()
	{
		if (Schema.Table(InventoryTableNames.InventoryOperations).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryOperations)
			.WithColumn("id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("source_type").AsInt16().NotNullable()
			.WithColumn("source_id").AsInt64().NotNullable()
			.WithColumn("actor_type").AsInt16().NotNullable()
			.WithColumn("actor_id").AsInt64().NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_operations_created_at")
			.OnTable(InventoryTableNames.InventoryOperations)
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_operations_source")
			.OnTable(InventoryTableNames.InventoryOperations)
			.OnColumn("source_type").Ascending()
			.OnColumn("source_id").Ascending()
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_operations_actor")
			.OnTable(InventoryTableNames.InventoryOperations)
			.OnColumn("actor_type").Ascending()
			.OnColumn("actor_id").Ascending()
			.OnColumn("created_at").Ascending();
	}

	private void CreateInventoryContents()
	{
		if (Schema.Table(InventoryTableNames.InventoryContents).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryContents)
			.WithColumn("owner_type").AsInt16().NotNullable()
			.WithColumn("owner_id").AsInt64().NotNullable()
			.WithColumn("inventory_type").AsInt16().NotNullable()
			.WithColumn("slot_index")
				.AsCustom("integer CHECK (slot_index >= 0)")
				.NotNullable()
			.WithColumn("item_instance_id").AsInt64().NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_inventory_contents")
			.OnTable(InventoryTableNames.InventoryContents)
			.Columns("owner_type", "owner_id", "inventory_type", "slot_index");

		_ = Create.Index("ux_inventory_contents_item_instance")
			.OnTable(InventoryTableNames.InventoryContents)
			.OnColumn("item_instance_id").Ascending()
			.WithOptions().Unique();
	}

	private void CreateInventoryOperationEntries()
	{
		if (Schema.Table(InventoryTableNames.InventoryOperationEntries).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryOperationEntries)
			.WithColumn("operation_id").AsGuid().NotNullable()
			.WithColumn("item_instance_id").AsInt64().NotNullable()
			.WithColumn("owner_type").AsInt16().NotNullable()
			.WithColumn("owner_id").AsInt64().NotNullable()
			.WithColumn("inventory_type").AsInt16().NotNullable()
			.WithColumn("direction").AsInt16().NotNullable()
			.WithColumn("reason").AsInt16().NotNullable()
			.WithColumn("quantity")
				.AsCustom("bigint CHECK (quantity > 0)")
				.NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_inventory_operation_entries")
			.OnTable(InventoryTableNames.InventoryOperationEntries)
			.Columns("operation_id", "item_instance_id", "direction");

		_ = Create.Index("ix_inventory_operation_entries_item_instance")
			.OnTable(InventoryTableNames.InventoryOperationEntries)
			.OnColumn("item_instance_id").Ascending();

		_ = Create.Index("ix_inventory_operation_entries_operation_created_at")
			.OnTable(InventoryTableNames.InventoryOperationEntries)
			.OnColumn("operation_id").Ascending()
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_operation_entries_inventory_created_at")
			.OnTable(InventoryTableNames.InventoryOperationEntries)
			.OnColumn("owner_type").Ascending()
			.OnColumn("owner_id").Ascending()
			.OnColumn("inventory_type").Ascending()
			.OnColumn("created_at").Ascending();
	}

	private void CreateInventoryItemTransfers()
	{
		if (Schema.Table(InventoryTableNames.InventoryItemTransfers).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.InventoryItemTransfers)
			.WithColumn("id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("operation_id").AsGuid().NotNullable()
			.WithColumn("item_instance_id").AsInt64().NotNullable()
			.WithColumn("quantity")
				.AsCustom("bigint CHECK (quantity > 0)")
				.NotNullable()
			.WithColumn("from_owner_type").AsInt16().NotNullable()
			.WithColumn("from_owner_id").AsInt64().NotNullable()
			.WithColumn("from_inventory_type").AsInt16().NotNullable()
			.WithColumn("to_owner_type").AsInt16().NotNullable()
			.WithColumn("to_owner_id").AsInt64().NotNullable()
			.WithColumn("to_inventory_type").AsInt16().NotNullable()
			.WithColumn("reason").AsInt16().NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_item_transfers_item_instance")
			.OnTable(InventoryTableNames.InventoryItemTransfers)
			.OnColumn("item_instance_id").Ascending()
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_item_transfers_operation_created_at")
			.OnTable(InventoryTableNames.InventoryItemTransfers)
			.OnColumn("operation_id").Ascending()
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_item_transfers_created_at")
			.OnTable(InventoryTableNames.InventoryItemTransfers)
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_item_transfers_from_inventory")
			.OnTable(InventoryTableNames.InventoryItemTransfers)
			.OnColumn("from_owner_type").Ascending()
			.OnColumn("from_owner_id").Ascending()
			.OnColumn("from_inventory_type").Ascending()
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_item_transfers_to_inventory")
			.OnTable(InventoryTableNames.InventoryItemTransfers)
			.OnColumn("to_owner_type").Ascending()
			.OnColumn("to_owner_id").Ascending()
			.OnColumn("to_inventory_type").Ascending()
			.OnColumn("created_at").Ascending();
	}

	private void CreateInventoryForeignKeys()
	{
		CreateForeignKeyIfMissing(
			"fk_inventories_inventory_template",
			InventoryTableNames.Inventories,
			["owner_type", "type"],
			InventoryTableNames.InventoryTemplates,
			["owner_type", "type"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_instances_definition",
			InventoryTableNames.InventoryItemInstances,
			["definition_id"],
			InventoryTableNames.InventoryItemDefinitions,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_instances_created_by_operation",
			InventoryTableNames.InventoryItemInstances,
			["created_by_operation_id"],
			InventoryTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_contents_inventory",
			InventoryTableNames.InventoryContents,
			["owner_type", "owner_id", "inventory_type"],
			InventoryTableNames.Inventories,
			["owner_type", "owner_id", "type"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_contents_item_instance",
			InventoryTableNames.InventoryContents,
			["item_instance_id"],
			InventoryTableNames.InventoryItemInstances,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_operation_entries_operation",
			InventoryTableNames.InventoryOperationEntries,
			["operation_id"],
			InventoryTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_operation_entries_item_instance",
			InventoryTableNames.InventoryOperationEntries,
			["item_instance_id"],
			InventoryTableNames.InventoryItemInstances,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_operation_entries_inventory",
			InventoryTableNames.InventoryOperationEntries,
			["owner_type", "owner_id", "inventory_type"],
			InventoryTableNames.Inventories,
			["owner_type", "owner_id", "type"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_transfers_operation",
			InventoryTableNames.InventoryItemTransfers,
			["operation_id"],
			InventoryTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_transfers_item_instance",
			InventoryTableNames.InventoryItemTransfers,
			["item_instance_id"],
			InventoryTableNames.InventoryItemInstances,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_transfers_from_inventory",
			InventoryTableNames.InventoryItemTransfers,
			["from_owner_type", "from_owner_id", "from_inventory_type"],
			InventoryTableNames.Inventories,
			["owner_type", "owner_id", "type"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_transfers_to_inventory",
			InventoryTableNames.InventoryItemTransfers,
			["to_owner_type", "to_owner_id", "to_inventory_type"],
			InventoryTableNames.Inventories,
			["owner_type", "owner_id", "type"]);
	}
}
