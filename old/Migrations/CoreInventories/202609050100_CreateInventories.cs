using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює предмети, інвентарі, їхній вміст та історію операцій.
/// </summary>
[Migration(202609050100)]
public sealed class CreateInventoriesMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		CreateInventories();
		CreateItems();
		CreateContents();
		CreateOperations();
		CreateOperationEntries();
		CreateOperationInventoryChanges();
		CreateForeignKeys();
	}

	/// <inheritdoc />
	public override void Down()
	{
		ExecuteSql("""
			DROP TABLE IF EXISTS
				inventory_item_transfers,
				inventory_operation_entries,
				inventory_operation_inventory_changes,
				inventory_contents,
				inventory_item_instances,
				inventory_operations,
				inventory_items,
				inventories,
				inventory_item_definitions,
				inventory_templates
			CASCADE;
			""");
	}

	private void CreateInventories()
	{
		if (Schema.Table(InventoryTableNames.Inventories).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.Inventories)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("owner_type").AsInt32().NotNullable()
			.WithColumn("owner_key_primary").AsInt64().NotNullable()
			.WithColumn("owner_key_secondary").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("type").AsInt32().NotNullable()
			.WithColumn("maximum_item_count").AsInt32().Nullable()
			.WithColumn("maximum_weight_grams").AsInt64().Nullable()
			.WithColumn("current_weight_grams").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ux_inventories_owner_type_owner_keys_type")
			.OnTable(InventoryTableNames.Inventories)
			.OnColumn("owner_type").Ascending()
			.OnColumn("owner_key_primary").Ascending()
			.OnColumn("owner_key_secondary").Ascending()
			.OnColumn("type").Ascending()
			.WithOptions().Unique();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Inventories}
			ADD CONSTRAINT ck_inventories_owner_type_positive CHECK (owner_type > 0),
			ADD CONSTRAINT ck_inventories_owner_key_primary_positive CHECK (owner_key_primary > 0),
			ADD CONSTRAINT ck_inventories_owner_key_secondary_non_negative CHECK (owner_key_secondary >= 0),
			ADD CONSTRAINT ck_inventories_type_positive CHECK (type > 0),
			ADD CONSTRAINT ck_inventories_maximum_item_count_positive CHECK (
				maximum_item_count IS NULL OR maximum_item_count > 0),
			ADD CONSTRAINT ck_inventories_maximum_weight_non_negative CHECK (
				maximum_weight_grams IS NULL OR maximum_weight_grams >= 0),
			ADD CONSTRAINT ck_inventories_current_weight_non_negative CHECK (current_weight_grams >= 0);
			""");
	}

	private void CreateItems()
	{
		if (Schema.Table(InventoryTableNames.Items).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.Items)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("type").AsInt32().NotNullable()
			.WithColumn("own_weight_grams").AsInt64().NotNullable()
			.WithColumn("weight_grams").AsInt64().NotNullable();

		_ = Create.Index("ix_inventory_items_type")
			.OnTable(InventoryTableNames.Items)
			.OnColumn("type").Ascending();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Items}
			ADD CONSTRAINT ck_inventory_items_type_positive CHECK (type > 0),
			ADD CONSTRAINT ck_inventory_items_own_weight_non_negative CHECK (own_weight_grams >= 0),
			ADD CONSTRAINT ck_inventory_items_weight_non_negative CHECK (weight_grams >= 0);
			""");
	}

	private void CreateContents()
	{
		if (Schema.Table(InventoryTableNames.Contents).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.Contents)
			.WithColumn("item_id").AsInt64().PrimaryKey()
			.WithColumn("inventory_id").AsInt64().NotNullable()
			.WithColumn("slot").AsInt32().Nullable()
			.WithColumn("placed_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ux_inventory_contents_inventory_slot")
			.OnTable(InventoryTableNames.Contents)
			.OnColumn("inventory_id").Ascending()
			.OnColumn("slot").Ascending()
			.WithOptions().Unique();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Contents}
			ADD CONSTRAINT ck_inventory_contents_slot_positive CHECK (slot IS NULL OR slot > 0);
			""");
	}

	private void CreateOperations()
	{
		if (Schema.Table(InventoryTableNames.Operations).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.Operations)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("type").AsInt32().NotNullable()
			.WithColumn("source_type").AsInt32().NotNullable()
			.WithColumn("source_key_primary").AsInt64().NotNullable()
			.WithColumn("source_key_secondary").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("actor_type").AsInt32().NotNullable()
			.WithColumn("actor_key_primary").AsInt64().NotNullable()
			.WithColumn("actor_key_secondary").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_inventory_operations_created_at")
			.OnTable(InventoryTableNames.Operations)
			.OnColumn("created_at").Descending();

		_ = Create.Index("ix_inventory_operations_source")
			.OnTable(InventoryTableNames.Operations)
			.OnColumn("source_type").Ascending()
			.OnColumn("source_key_primary").Ascending()
			.OnColumn("source_key_secondary").Ascending();

		_ = Create.Index("ix_inventory_operations_actor")
			.OnTable(InventoryTableNames.Operations)
			.OnColumn("actor_type").Ascending()
			.OnColumn("actor_key_primary").Ascending()
			.OnColumn("actor_key_secondary").Ascending();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Operations}
			ADD CONSTRAINT ck_inventory_operations_type_positive CHECK (type > 0),
			ADD CONSTRAINT ck_inventory_operations_source_type_positive CHECK (source_type > 0),
			ADD CONSTRAINT ck_inventory_operations_source_key_primary_positive CHECK (source_key_primary > 0),
			ADD CONSTRAINT ck_inventory_operations_source_key_secondary_non_negative CHECK (source_key_secondary >= 0),
			ADD CONSTRAINT ck_inventory_operations_actor_type_positive CHECK (actor_type > 0),
			ADD CONSTRAINT ck_inventory_operations_actor_key_primary_positive CHECK (actor_key_primary > 0),
			ADD CONSTRAINT ck_inventory_operations_actor_key_secondary_non_negative CHECK (actor_key_secondary >= 0);
			""");
	}

	private void CreateOperationEntries()
	{
		if (Schema.Table(InventoryTableNames.OperationEntries).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.OperationEntries)
			.WithColumn("operation_id").AsInt64().NotNullable()
			.WithColumn("item_id").AsInt64().NotNullable()
			.WithColumn("item_type").AsInt32().NotNullable()
			.WithColumn("from_inventory_id").AsInt64().Nullable()
			.WithColumn("from_slot").AsInt32().Nullable()
			.WithColumn("from_weight_grams").AsInt64().Nullable()
			.WithColumn("to_inventory_id").AsInt64().Nullable()
			.WithColumn("to_slot").AsInt32().Nullable()
			.WithColumn("to_weight_grams").AsInt64().Nullable();

		_ = Create.PrimaryKey("pk_inventory_operation_entries")
			.OnTable(InventoryTableNames.OperationEntries)
			.Columns("operation_id", "item_id");

		_ = Create.Index("ix_inventory_operation_entries_item")
			.OnTable(InventoryTableNames.OperationEntries)
			.OnColumn("item_id").Ascending();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.OperationEntries}
			ADD CONSTRAINT ck_inventory_operation_entries_item_type_positive CHECK (item_type > 0),
			ADD CONSTRAINT ck_inventory_operation_entries_from_slot_positive CHECK (from_slot IS NULL OR from_slot > 0),
			ADD CONSTRAINT ck_inventory_operation_entries_to_slot_positive CHECK (to_slot IS NULL OR to_slot > 0),
			ADD CONSTRAINT ck_inventory_operation_entries_location CHECK (
				(from_inventory_id IS NULL AND from_slot IS NULL AND from_weight_grams IS NULL)
				OR (from_inventory_id IS NOT NULL)),
			ADD CONSTRAINT ck_inventory_operation_entries_target CHECK (
				(to_inventory_id IS NULL AND to_slot IS NULL AND to_weight_grams IS NULL)
				OR (to_inventory_id IS NOT NULL)),
			ADD CONSTRAINT ck_inventory_operation_entries_from_weight_non_negative CHECK (
				from_weight_grams IS NULL OR from_weight_grams >= 0),
			ADD CONSTRAINT ck_inventory_operation_entries_to_weight_non_negative CHECK (
				to_weight_grams IS NULL OR to_weight_grams >= 0);
			""");
	}

	private void CreateOperationInventoryChanges()
	{
		if (Schema.Table(InventoryTableNames.OperationInventoryChanges).Exists())
		{
			return;
		}

		_ = Create.Table(InventoryTableNames.OperationInventoryChanges)
			.WithColumn("operation_id").AsInt64().NotNullable()
			.WithColumn("inventory_id").AsInt64().NotNullable()
			.WithColumn("from_maximum_item_count").AsInt32().Nullable()
			.WithColumn("to_maximum_item_count").AsInt32().Nullable()
			.WithColumn("from_maximum_weight_grams").AsInt64().Nullable()
			.WithColumn("to_maximum_weight_grams").AsInt64().Nullable();

		_ = Create.PrimaryKey("pk_inventory_operation_inventory_changes")
			.OnTable(InventoryTableNames.OperationInventoryChanges)
			.Columns("operation_id", "inventory_id");

		_ = Create.Index("ix_inventory_operation_inventory_changes_inventory")
			.OnTable(InventoryTableNames.OperationInventoryChanges)
			.OnColumn("inventory_id").Ascending();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.OperationInventoryChanges}
			ADD CONSTRAINT ck_inventory_operation_inventory_changes_from_positive CHECK (
				from_maximum_item_count IS NULL OR from_maximum_item_count > 0),
			ADD CONSTRAINT ck_inventory_operation_inventory_changes_to_positive CHECK (
				to_maximum_item_count IS NULL OR to_maximum_item_count > 0),
			ADD CONSTRAINT ck_inventory_operation_inventory_changes_from_weight_non_negative CHECK (
				from_maximum_weight_grams IS NULL OR from_maximum_weight_grams >= 0),
			ADD CONSTRAINT ck_inventory_operation_inventory_changes_to_weight_non_negative CHECK (
				to_maximum_weight_grams IS NULL OR to_maximum_weight_grams >= 0);
			""");
	}

	private void CreateForeignKeys()
	{
		_ = Create.ForeignKey("fk_inventory_contents_item")
			.FromTable(InventoryTableNames.Contents).ForeignColumn("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumn("id").OnDelete(Rule.Cascade);

		_ = Create.ForeignKey("fk_inventory_contents_inventory")
			.FromTable(InventoryTableNames.Contents).ForeignColumn("inventory_id")
			.ToTable(InventoryTableNames.Inventories).PrimaryColumn("id").OnDelete(Rule.Cascade);

		_ = Create.ForeignKey("fk_inventory_operation_entries_operation")
			.FromTable(InventoryTableNames.OperationEntries).ForeignColumn("operation_id")
			.ToTable(InventoryTableNames.Operations).PrimaryColumn("id").OnDelete(Rule.Cascade);

		_ = Create.ForeignKey("fk_inventory_operation_entries_item")
			.FromTable(InventoryTableNames.OperationEntries).ForeignColumn("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumn("id");

		_ = Create.ForeignKey("fk_inventory_operation_entries_from_inventory")
			.FromTable(InventoryTableNames.OperationEntries).ForeignColumn("from_inventory_id")
			.ToTable(InventoryTableNames.Inventories).PrimaryColumn("id");

		_ = Create.ForeignKey("fk_inventory_operation_entries_to_inventory")
			.FromTable(InventoryTableNames.OperationEntries).ForeignColumn("to_inventory_id")
			.ToTable(InventoryTableNames.Inventories).PrimaryColumn("id");

		_ = Create.ForeignKey("fk_inventory_operation_inventory_changes_operation")
			.FromTable(InventoryTableNames.OperationInventoryChanges).ForeignColumn("operation_id")
			.ToTable(InventoryTableNames.Operations).PrimaryColumn("id").OnDelete(Rule.Cascade);

		_ = Create.ForeignKey("fk_inventory_operation_inventory_changes_inventory")
			.FromTable(InventoryTableNames.OperationInventoryChanges).ForeignColumn("inventory_id")
			.ToTable(InventoryTableNames.Inventories).PrimaryColumn("id");
	}
}
