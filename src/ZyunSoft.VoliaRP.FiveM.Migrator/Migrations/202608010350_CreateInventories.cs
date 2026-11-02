using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює спільні таблиці інвентарів, розміщення предметів та історії їхніх операцій.
/// </summary>
[Migration(202608010350)]
public sealed class CreateInventoriesMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		_ = Create.Table(InventoryTableNames.ItemTemplates)
			.WithColumn("code").AsString(128).NotNullable().PrimaryKey()
			.WithColumn("weight_grams").AsInt64().NotNullable()
			.WithColumn("maximum_stack_size").AsInt32().NotNullable();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.ItemTemplates}
			ADD CONSTRAINT ck_inventory_item_templates_code_non_empty CHECK (length(trim(code)) > 0),
			ADD CONSTRAINT ck_inventory_item_templates_weight_non_negative CHECK (weight_grams >= 0),
			ADD CONSTRAINT ck_inventory_item_templates_stack_size_positive CHECK (maximum_stack_size > 0);
			""");

		_ = Create.Table(InventoryTableNames.Items)
			.WithColumn("id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("quantity").AsInt32().NotNullable();

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Items}
			ADD CONSTRAINT ck_inventory_items_quantity_positive CHECK (quantity > 0);
			""");

		_ = Create.Table(InventoryTableNames.Inventories)
			.WithColumn("id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("owner_type").AsInt16().NotNullable()
			.WithColumn("revision").AsInt64().NotNullable();

		_ = Create.ForeignKey("fk_inventories_item")
			.FromTable(InventoryTableNames.Inventories).ForeignColumns("id")
			.ToTable(InventoryTableNames.Items).PrimaryColumns("id").OnDelete(Rule.Cascade);

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Inventories}
			ADD CONSTRAINT ck_inventories_owner_type_positive CHECK (owner_type > 0),
			ADD CONSTRAINT ck_inventories_revision_positive CHECK (revision > 0);
			""");

		_ = Create.Index("ix_inventories_owner_type").OnTable(InventoryTableNames.Inventories).OnColumn("owner_type").Ascending();

		_ = Create.Table(InventoryTableNames.Contents)
			.WithColumn("inventory_id").AsGuid().NotNullable()
			.WithColumn("slot").AsInt32().NotNullable()
			.WithColumn("item_id").AsGuid().NotNullable();

		_ = Create.PrimaryKey("pk_inventory_contents").OnTable(InventoryTableNames.Contents).Columns("inventory_id", "slot");

		_ = Create.UniqueConstraint("ux_inventory_contents_item_id").OnTable(InventoryTableNames.Contents).Columns("item_id");

		_ = Create.ForeignKey("fk_inventory_contents_inventory")
			.FromTable(InventoryTableNames.Contents).ForeignColumns("inventory_id")
			.ToTable(InventoryTableNames.Inventories).PrimaryColumns("id").OnDelete(Rule.Cascade);

		_ = Create.ForeignKey("fk_inventory_contents_item")
			.FromTable(InventoryTableNames.Contents).ForeignColumns("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumns("id").OnDelete(Rule.Cascade);

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Contents}
			ADD CONSTRAINT ck_inventory_contents_slot_positive CHECK (slot > 0),
			ADD CONSTRAINT ck_inventory_contents_no_self_containment CHECK (inventory_id <> item_id);
			""");

		_ = Create.Table(InventoryTableNames.Operations)
			.WithColumn("id").AsInt64().NotNullable().Identity().PrimaryKey()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("source_type").AsInt16().NotNullable()
			.WithColumn("source_id").AsGuid().NotNullable()
			.WithColumn("actor_type").AsInt16().NotNullable()
			.WithColumn("actor_id").AsGuid().NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable().WithDefault(SystemMethods.CurrentUTCDateTime);

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.Operations}
			ADD CONSTRAINT ck_inventory_operations_type_positive CHECK (type > 0),
			ADD CONSTRAINT ck_inventory_operations_source_type_positive CHECK (source_type > 0),
			ADD CONSTRAINT ck_inventory_operations_source_id_non_empty CHECK (source_id <> '00000000-0000-0000-0000-000000000000'),
			ADD CONSTRAINT ck_inventory_operations_actor_type_positive CHECK (actor_type > 0),
			ADD CONSTRAINT ck_inventory_operations_actor_id_non_empty CHECK (actor_id <> '00000000-0000-0000-0000-000000000000');
			""");

		_ = Create.Index("ix_inventory_operations_created_at").OnTable(InventoryTableNames.Operations).OnColumn("created_at").Descending();

		_ = Create.Index("ix_inventory_operations_source").OnTable(InventoryTableNames.Operations).OnColumn("source_type").Ascending().OnColumn("source_id").Ascending();

		_ = Create.Index("ix_inventory_operations_actor").OnTable(InventoryTableNames.Operations).OnColumn("actor_type").Ascending().OnColumn("actor_id").Ascending();

		_ = Create.Table(InventoryTableNames.OperationItems)
			.WithColumn("operation_id").AsInt64().NotNullable()
			.WithColumn("item_id").AsGuid().NotNullable()
			.WithColumn("from_inventory_id").AsGuid().Nullable()
			.WithColumn("from_slot").AsInt32().Nullable()
			.WithColumn("from_quantity").AsInt32().Nullable()
			.WithColumn("from_weight_grams").AsInt64().Nullable()
			.WithColumn("to_inventory_id").AsGuid().Nullable()
			.WithColumn("to_slot").AsInt32().Nullable()
			.WithColumn("to_quantity").AsInt32().Nullable()
			.WithColumn("to_weight_grams").AsInt64().Nullable();

		_ = Create.PrimaryKey("pk_inventory_operation_items").OnTable(InventoryTableNames.OperationItems).Columns("operation_id", "item_id");

		_ = Create.ForeignKey("fk_inventory_operation_items_operation")
			.FromTable(InventoryTableNames.OperationItems).ForeignColumns("operation_id")
			.ToTable(InventoryTableNames.Operations).PrimaryColumns("id").OnDelete(Rule.Cascade);

		ExecuteSql($"""
			ALTER TABLE {InventoryTableNames.OperationItems}
			ADD CONSTRAINT ck_inventory_operation_items_location CHECK ( (from_inventory_id IS NULL
				AND from_slot IS NULL
				AND from_quantity IS NULL
				AND from_weight_grams IS NULL)
				OR (from_inventory_id IS NOT NULL
				AND from_slot IS NOT NULL
				AND from_slot > 0
				AND from_quantity IS NOT NULL
				AND from_quantity > 0
				AND from_weight_grams IS NOT NULL
				AND from_weight_grams >= 0)),
			ADD CONSTRAINT ck_inventory_operation_items_target CHECK ( (to_inventory_id IS NULL
				AND to_slot IS NULL
				AND to_quantity IS NULL
				AND to_weight_grams IS NULL)
				OR (to_inventory_id IS NOT NULL
				AND to_slot IS NOT NULL
				AND to_slot > 0
				AND to_quantity IS NOT NULL
				AND to_quantity > 0
				AND to_weight_grams IS NOT NULL
				AND to_weight_grams >= 0)),
			ADD CONSTRAINT ck_inventory_operation_items_location_required CHECK ( from_inventory_id IS NOT NULL OR to_inventory_id IS NOT NULL);
			""");

		_ = Create.Index("ix_inventory_operation_items_item").OnTable(InventoryTableNames.OperationItems).OnColumn("item_id").Ascending();

		// PostgreSQL partial index excludes absent locations.
		ExecuteSql($"CREATE INDEX ix_inventory_operation_items_from_inventory ON {InventoryTableNames.OperationItems} (from_inventory_id) WHERE from_inventory_id IS NOT NULL;");

		// PostgreSQL partial index excludes absent locations.
		ExecuteSql($"CREATE INDEX ix_inventory_operation_items_to_inventory ON {InventoryTableNames.OperationItems} (to_inventory_id) WHERE to_inventory_id IS NOT NULL;");
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(InventoryTableNames.OperationItems);
		DeleteTableIfExists(InventoryTableNames.Operations);
		DeleteTableIfExists(InventoryTableNames.Contents);
		DeleteTableIfExists(InventoryTableNames.Inventories);
		DeleteTableIfExists(InventoryTableNames.Items);
		DeleteTableIfExists(InventoryTableNames.ItemTemplates);
	}
}
