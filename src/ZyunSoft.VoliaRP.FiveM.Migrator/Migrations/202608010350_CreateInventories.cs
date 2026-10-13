using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Clothing;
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
		ExecuteSql($"""
			CREATE TABLE {InventoryTableNames.ItemTemplates} (
				code varchar(128) PRIMARY KEY,
				weight_grams bigint NOT NULL,
				maximum_stack_size integer NOT NULL,
				CONSTRAINT ck_inventory_item_templates_code_non_empty CHECK (length(trim(code)) > 0),
				CONSTRAINT ck_inventory_item_templates_weight_non_negative CHECK (weight_grams >= 0),
				CONSTRAINT ck_inventory_item_templates_stack_size_positive CHECK (maximum_stack_size > 0)
			);

			CREATE TABLE {InventoryTableNames.Items} (
				id uuid PRIMARY KEY,
				quantity integer NOT NULL,
				CONSTRAINT ck_inventory_items_quantity_positive CHECK (quantity > 0)
			);

			CREATE TABLE {InventoryTableNames.Inventories} (
				id uuid PRIMARY KEY,
				owner_type smallint NOT NULL,
				revision bigint NOT NULL,
				CONSTRAINT ck_inventories_owner_type_positive CHECK (owner_type > 0),
				CONSTRAINT ck_inventories_revision_positive CHECK (revision > 0),
				CONSTRAINT fk_inventories_item FOREIGN KEY (id)
				REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE INDEX ix_inventories_owner_type ON {InventoryTableNames.Inventories} (owner_type);

			CREATE TABLE {InventoryTableNames.Contents} (
				inventory_id uuid NOT NULL,
				slot integer NOT NULL,
				item_id uuid NOT NULL,
				CONSTRAINT pk_inventory_contents PRIMARY KEY (inventory_id, slot),
				CONSTRAINT ux_inventory_contents_item_id UNIQUE (item_id),
				CONSTRAINT ck_inventory_contents_slot_positive CHECK (slot > 0),
				CONSTRAINT ck_inventory_contents_no_self_containment CHECK (inventory_id <> item_id),
				CONSTRAINT fk_inventory_contents_inventory FOREIGN KEY (inventory_id)
				REFERENCES {InventoryTableNames.Inventories} (id) ON DELETE CASCADE,
				CONSTRAINT fk_inventory_contents_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE TABLE {InventoryTableNames.Operations} (
				id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
				type smallint NOT NULL,
				source_type smallint NOT NULL,
				source_id uuid NOT NULL,
				actor_type smallint NOT NULL,
				actor_id uuid NOT NULL,
				created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
				CONSTRAINT ck_inventory_operations_type_positive CHECK (type > 0),
				CONSTRAINT ck_inventory_operations_source_type_positive CHECK (source_type > 0),
				CONSTRAINT ck_inventory_operations_source_id_non_empty CHECK (source_id <> '00000000-0000-0000-0000-000000000000'),
				CONSTRAINT ck_inventory_operations_actor_type_positive CHECK (actor_type > 0),
				CONSTRAINT ck_inventory_operations_actor_id_non_empty CHECK (actor_id <> '00000000-0000-0000-0000-000000000000')
			);

			CREATE INDEX ix_inventory_operations_created_at
				ON {InventoryTableNames.Operations} (created_at DESC);
			CREATE INDEX ix_inventory_operations_source
				ON {InventoryTableNames.Operations} (source_type, source_id);
			CREATE INDEX ix_inventory_operations_actor
				ON {InventoryTableNames.Operations} (actor_type, actor_id);

			CREATE TABLE {InventoryTableNames.OperationItems} (
				operation_id bigint NOT NULL,
				item_id uuid NOT NULL,
				from_inventory_id uuid NULL,
				from_slot integer NULL,
				from_quantity integer NULL,
				from_weight_grams bigint NULL,
				to_inventory_id uuid NULL,
				to_slot integer NULL,
				to_quantity integer NULL,
				to_weight_grams bigint NULL,
				CONSTRAINT pk_inventory_operation_items PRIMARY KEY (operation_id, item_id),
				CONSTRAINT ck_inventory_operation_items_location CHECK (
					(from_inventory_id IS NULL AND from_slot IS NULL AND from_quantity IS NULL AND from_weight_grams IS NULL)
					OR (from_inventory_id IS NOT NULL AND from_slot IS NOT NULL AND from_slot > 0
						AND from_quantity IS NOT NULL AND from_quantity > 0
						AND from_weight_grams IS NOT NULL AND from_weight_grams >= 0)),
				CONSTRAINT ck_inventory_operation_items_target CHECK (
					(to_inventory_id IS NULL AND to_slot IS NULL AND to_quantity IS NULL AND to_weight_grams IS NULL)
					OR (to_inventory_id IS NOT NULL AND to_slot IS NOT NULL AND to_slot > 0
						AND to_quantity IS NOT NULL AND to_quantity > 0
						AND to_weight_grams IS NOT NULL AND to_weight_grams >= 0)),
				CONSTRAINT ck_inventory_operation_items_location_required CHECK (
					from_inventory_id IS NOT NULL OR to_inventory_id IS NOT NULL),
				CONSTRAINT fk_inventory_operation_items_operation FOREIGN KEY (operation_id)
				REFERENCES {InventoryTableNames.Operations} (id) ON DELETE CASCADE
			);

			CREATE INDEX ix_inventory_operation_items_item
				ON {InventoryTableNames.OperationItems} (item_id);
			CREATE INDEX ix_inventory_operation_items_from_inventory
				ON {InventoryTableNames.OperationItems} (from_inventory_id)
				WHERE from_inventory_id IS NOT NULL;
			CREATE INDEX ix_inventory_operation_items_to_inventory
				ON {InventoryTableNames.OperationItems} (to_inventory_id)
				WHERE to_inventory_id IS NOT NULL;

			CREATE TABLE {ClothingTableNames.ItemTemplates} (
				code varchar(128) PRIMARY KEY,
				clothing_type smallint NOT NULL,
				CONSTRAINT ck_clothing_item_templates_type_supported CHECK (clothing_type BETWEEN 1 AND 15),
				CONSTRAINT ck_clothing_item_templates_code_non_empty CHECK (length(trim(code)) > 0),
				CONSTRAINT fk_clothing_item_templates_inventory_template FOREIGN KEY (code)
					REFERENCES {InventoryTableNames.ItemTemplates} (code)
			);

			CREATE TABLE {ClothingTableNames.Items} (
				item_id uuid PRIMARY KEY,
				code varchar(128) NOT NULL,
				CONSTRAINT fk_clothing_items_template FOREIGN KEY (code)
					REFERENCES {ClothingTableNames.ItemTemplates} (code),
				CONSTRAINT fk_clothing_items_inventory_item FOREIGN KEY (item_id)
				REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE TABLE {BackpackTableNames.ItemTemplates} (
				code varchar(128) PRIMARY KEY,
				initial_slot_count smallint NOT NULL,
				CONSTRAINT ck_backpack_item_templates_initial_slot_count CHECK (initial_slot_count IN (10, 20, 30)),
				CONSTRAINT fk_backpack_item_templates_inventory_template FOREIGN KEY (code)
					REFERENCES {InventoryTableNames.ItemTemplates} (code)
			);

			CREATE TABLE {BackpackTableNames.Items} (
				item_id uuid PRIMARY KEY,
				code varchar(128) NOT NULL,
				CONSTRAINT fk_backpack_items_template FOREIGN KEY (code)
					REFERENCES {BackpackTableNames.ItemTemplates} (code),
				CONSTRAINT fk_backpack_items_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE TABLE {BackpackTableNames.ExpansionItemTemplates} (
				code varchar(128) PRIMARY KEY,
				required_slot_count smallint NOT NULL,
				resulting_slot_count smallint NOT NULL,
				price numeric(18, 2) NOT NULL,
				CONSTRAINT ck_backpack_expansion_item_templates_price_non_negative CHECK (price >= 0),
				CONSTRAINT ck_backpack_expansion_item_templates_transition CHECK (
					(required_slot_count = 10 AND resulting_slot_count = 20)
					OR (required_slot_count = 20 AND resulting_slot_count = 30)),
				CONSTRAINT fk_backpack_expansion_item_templates_inventory_template FOREIGN KEY (code)
					REFERENCES {InventoryTableNames.ItemTemplates} (code)
			);

			CREATE TABLE {BackpackTableNames.ExpansionItems} (
				item_id uuid PRIMARY KEY,
				code varchar(128) NOT NULL,
				CONSTRAINT fk_backpack_expansion_items_template FOREIGN KEY (code)
					REFERENCES {BackpackTableNames.ExpansionItemTemplates} (code),
				CONSTRAINT fk_backpack_expansion_items_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE TABLE {ClothingTableNames.Outfits} (
				item_id uuid PRIMARY KEY,
				name varchar(64) NOT NULL,
				CONSTRAINT ck_clothing_outfits_name_non_empty CHECK (length(trim(name)) > 0),
				CONSTRAINT fk_clothing_outfits_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);
			""");
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(BackpackTableNames.ExpansionItems);
		DeleteTableIfExists(BackpackTableNames.ExpansionItemTemplates);
		DeleteTableIfExists(BackpackTableNames.Items);
		DeleteTableIfExists(BackpackTableNames.ItemTemplates);
		DeleteTableIfExists(ClothingTableNames.Outfits);
		DeleteTableIfExists(ClothingTableNames.Items);
		DeleteTableIfExists(ClothingTableNames.ItemTemplates);
		DeleteTableIfExists(InventoryTableNames.OperationItems);
		DeleteTableIfExists(InventoryTableNames.Operations);
		DeleteTableIfExists(InventoryTableNames.Contents);
		DeleteTableIfExists(InventoryTableNames.Inventories);
		DeleteTableIfExists(InventoryTableNames.Items);
		DeleteTableIfExists(InventoryTableNames.ItemTemplates);
	}
}
