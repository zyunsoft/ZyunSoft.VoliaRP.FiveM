using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Constants;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює шаблони та екземпляри універсальних інвентарів.
/// </summary>
[Migration(202609050100)]
public sealed class CreateInventories : Migration
{
	/// <inheritdoc />
	public override void Up()
	{
		CreateInventoryTemplates();
		CreateInventoryRecords();
		CreateInventoryTemplateForeignKey();
		CreateInventoryItemDefinitions();
		CreateInventoryOperations();
		CreateInventoryItemInstances();
		CreateInventoryContents();
		CreateInventoryOperationEntries();
		CreateInventoryTransfers();
		CreateInventoryForeignKeys();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteLegacyInventoryTables();
		DeleteInventoryTransfers();
		DeleteInventoryOperationEntries();
		DeleteInventoryContents();
		DeleteInventoryItemInstances();
		DeleteInventoryOperations();
		DeleteInventoryItemDefinitions();
		DeleteInventories();
		DeleteInventoryTemplates();
	}

	private void DeleteLegacyInventoryTables()
	{
		DeleteTableIfExists("item_transfers");
		DeleteTableIfExists("item_operation_items");
		DeleteTableIfExists("inventory_items");
		DeleteTableIfExists("item_instances");
		DeleteTableIfExists("item_operations");
		DeleteTableIfExists("item_definitions");
	}

	private void DeleteTableIfExists(string tableName)
	{
		if (Schema.Table(tableName).Exists())
		{
			_ = Delete.Table(tableName);
		}
	}

	private void CreateInventoryTemplates()
	{
		if (Schema.Table(DatabaseTableNames.InventoryTemplates).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryTemplates)
			.WithColumn("owner_type").AsInt16().NotNullable()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("slot_count")
				.AsCustom("integer CHECK (slot_count >= 0)")
				.NotNullable()
			.WithColumn("max_weight_grams")
				.AsCustom("integer CHECK (max_weight_grams IS NULL OR max_weight_grams >= 0)")
				.Nullable()
			.WithColumn("allow_nested").AsBoolean().NotNullable()
				.WithDefaultValue(false)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_inventory_templates")
			.OnTable(DatabaseTableNames.InventoryTemplates)
			.Columns("owner_type", "type");
	}

	private void CreateInventoryRecords()
	{
		if (Schema.Table(DatabaseTableNames.Inventories).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.Inventories)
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
			.OnTable(DatabaseTableNames.Inventories)
			.Columns("owner_type", "owner_id", "type");
	}

	private void CreateInventoryTemplateForeignKey()
	{
		if (Schema.Table(DatabaseTableNames.Inventories)
				.Constraint("fk_inventories_inventory_template")
				.Exists())
		{
			return;
		}

		_ = Create.ForeignKey("fk_inventories_inventory_template")
			.FromTable(DatabaseTableNames.Inventories)
			.ForeignColumns("owner_type", "type")
			.ToTable(DatabaseTableNames.InventoryTemplates)
			.PrimaryColumns("owner_type", "type");
	}

	private void CreateInventoryItemDefinitions()
	{
		if (Schema.Table(DatabaseTableNames.InventoryItemDefinitions).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryItemDefinitions)
			.WithColumn("id").AsInt64().NotNullable().PrimaryKey().Identity()
			.WithColumn("code").AsString(256).NotNullable()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("unit_weight_grams")
				.AsCustom("bigint CHECK (unit_weight_grams >= 0)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("is_stackable").AsBoolean().NotNullable()
				.WithDefaultValue(false)
			.WithColumn("max_stack_quantity")
				.AsCustom("integer CHECK (max_stack_quantity > 0)")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ux_inventory_item_definitions_code")
			.OnTable(DatabaseTableNames.InventoryItemDefinitions)
			.OnColumn("code").Ascending()
			.WithOptions().Unique();
	}

	private void CreateInventoryItemInstances()
	{
		if (Schema.Table(DatabaseTableNames.InventoryItemInstances).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryItemInstances)
			.WithColumn("id").AsInt64().NotNullable().PrimaryKey().Identity()
			.WithColumn("definition_id").AsInt64().NotNullable()
			.WithColumn("quantity")
				.AsCustom("integer CHECK (quantity > 0)")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("status").AsInt16().NotNullable()
				.WithDefaultValue(1)
			.WithColumn("created_by_operation_id").AsGuid().NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_item_instances_definition")
			.OnTable(DatabaseTableNames.InventoryItemInstances)
			.OnColumn("definition_id").Ascending();

		_ = Create.Index("ix_inventory_item_instances_created_by_operation")
			.OnTable(DatabaseTableNames.InventoryItemInstances)
			.OnColumn("created_by_operation_id").Ascending();
	}

	private void CreateInventoryOperations()
	{
		if (Schema.Table(DatabaseTableNames.InventoryOperations).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryOperations)
			.WithColumn("id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("source_type").AsInt16().Nullable()
			.WithColumn("source_id").AsInt64().Nullable()
			.WithColumn("actor_type").AsInt16().Nullable()
			.WithColumn("actor_id").AsInt64().Nullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_operations_created_at")
			.OnTable(DatabaseTableNames.InventoryOperations)
			.OnColumn("created_at").Ascending();
	}

	private void CreateInventoryContents()
	{
		if (Schema.Table(DatabaseTableNames.InventoryContents).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryContents)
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
			.OnTable(DatabaseTableNames.InventoryContents)
			.Columns("owner_type", "owner_id", "inventory_type", "slot_index");

		_ = Create.Index("ux_inventory_contents_item_instance")
			.OnTable(DatabaseTableNames.InventoryContents)
			.OnColumn("item_instance_id").Ascending()
			.WithOptions().Unique();
	}

	private void CreateInventoryOperationEntries()
	{
		if (Schema.Table(DatabaseTableNames.InventoryOperationEntries).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryOperationEntries)
			.WithColumn("operation_id").AsGuid().NotNullable()
			.WithColumn("item_instance_id").AsInt64().NotNullable()
			.WithColumn("direction").AsInt16().NotNullable()
			.WithColumn("quantity")
				.AsCustom("integer CHECK (quantity > 0)")
				.NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_inventory_operation_entries")
			.OnTable(DatabaseTableNames.InventoryOperationEntries)
			.Columns("operation_id", "item_instance_id", "direction");

		_ = Create.Index("ix_inventory_operation_entries_item_instance")
			.OnTable(DatabaseTableNames.InventoryOperationEntries)
			.OnColumn("item_instance_id").Ascending();
	}

	private void CreateInventoryTransfers()
	{
		if (Schema.Table(DatabaseTableNames.InventoryTransfers).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.InventoryTransfers)
			.WithColumn("id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("operation_id").AsGuid().NotNullable()
			.WithColumn("item_instance_id").AsInt64().NotNullable()
			.WithColumn("quantity")
				.AsCustom("integer CHECK (quantity > 0)")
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

		_ = Create.Index("ix_inventory_transfers_item_instance")
			.OnTable(DatabaseTableNames.InventoryTransfers)
			.OnColumn("item_instance_id").Ascending();

		_ = Create.Index("ix_inventory_transfers_created_at")
			.OnTable(DatabaseTableNames.InventoryTransfers)
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_transfers_from_inventory")
			.OnTable(DatabaseTableNames.InventoryTransfers)
			.OnColumn("from_owner_type").Ascending()
			.OnColumn("from_owner_id").Ascending()
			.OnColumn("from_inventory_type").Ascending()
			.OnColumn("created_at").Ascending();

		_ = Create.Index("ix_inventory_transfers_to_inventory")
			.OnTable(DatabaseTableNames.InventoryTransfers)
			.OnColumn("to_owner_type").Ascending()
			.OnColumn("to_owner_id").Ascending()
			.OnColumn("to_inventory_type").Ascending()
			.OnColumn("created_at").Ascending();
	}

	private void CreateInventoryForeignKeys()
	{
		CreateForeignKeyIfMissing(
			"fk_inventory_item_instances_definition",
			DatabaseTableNames.InventoryItemInstances,
			["definition_id"],
			DatabaseTableNames.InventoryItemDefinitions,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_item_instances_created_by_operation",
			DatabaseTableNames.InventoryItemInstances,
			["created_by_operation_id"],
			DatabaseTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_contents_inventory",
			DatabaseTableNames.InventoryContents,
			["owner_type", "owner_id", "inventory_type"],
			DatabaseTableNames.Inventories,
			["owner_type", "owner_id", "type"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_contents_item_instance",
			DatabaseTableNames.InventoryContents,
			["item_instance_id"],
			DatabaseTableNames.InventoryItemInstances,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_operation_entries_operation",
			DatabaseTableNames.InventoryOperationEntries,
			["operation_id"],
			DatabaseTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_operation_entries_item_instance",
			DatabaseTableNames.InventoryOperationEntries,
			["item_instance_id"],
			DatabaseTableNames.InventoryItemInstances,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_transfers_operation",
			DatabaseTableNames.InventoryTransfers,
			["operation_id"],
			DatabaseTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_transfers_item_instance",
			DatabaseTableNames.InventoryTransfers,
			["item_instance_id"],
			DatabaseTableNames.InventoryItemInstances,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_transfers_from_inventory",
			DatabaseTableNames.InventoryTransfers,
			["from_owner_type", "from_owner_id", "from_inventory_type"],
			DatabaseTableNames.Inventories,
			["owner_type", "owner_id", "type"]);

		CreateForeignKeyIfMissing(
			"fk_inventory_transfers_to_inventory",
			DatabaseTableNames.InventoryTransfers,
			["to_owner_type", "to_owner_id", "to_inventory_type"],
			DatabaseTableNames.Inventories,
			["owner_type", "owner_id", "type"]);
	}

	private void CreateForeignKeyIfMissing(
		string name,
		string fromTable,
		string[] foreignColumns,
		string toTable,
		string[] primaryColumns)
	{
		if (Schema.Table(fromTable).Constraint(name).Exists())
		{
			return;
		}

		_ = Create.ForeignKey(name)
			.FromTable(fromTable)
			.ForeignColumns(foreignColumns)
			.ToTable(toTable)
			.PrimaryColumns(primaryColumns);
	}

	private void DeleteInventoryTransfers()
	{
		if (Schema.Table(DatabaseTableNames.InventoryTransfers).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryTransfers);
		}
	}

	private void DeleteInventoryOperationEntries()
	{
		if (Schema.Table(DatabaseTableNames.InventoryOperationEntries).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryOperationEntries);
		}
	}

	private void DeleteInventoryContents()
	{
		if (Schema.Table(DatabaseTableNames.InventoryContents).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryContents);
		}
	}

	private void DeleteInventoryOperations()
	{
		if (Schema.Table(DatabaseTableNames.InventoryOperations).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryOperations);
		}
	}

	private void DeleteInventoryItemInstances()
	{
		if (Schema.Table(DatabaseTableNames.InventoryItemInstances).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryItemInstances);
		}
	}

	private void DeleteInventoryItemDefinitions()
	{
		if (Schema.Table(DatabaseTableNames.InventoryItemDefinitions).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryItemDefinitions);
		}
	}

	private void DeleteInventories()
	{
		if (Schema.Table(DatabaseTableNames.Inventories).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.Inventories);
		}
	}

	private void DeleteInventoryTemplates()
	{
		if (Schema.Table(DatabaseTableNames.InventoryTemplates).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryTemplates);
		}
	}
}
