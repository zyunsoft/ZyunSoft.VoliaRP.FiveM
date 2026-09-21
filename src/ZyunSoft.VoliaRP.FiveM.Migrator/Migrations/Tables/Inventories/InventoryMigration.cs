using System.Globalization;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

/// <summary>
/// Базова міграція зі спільними seed-операціями інвентарів.
/// </summary>
public abstract class InventoryMigration : DatabaseMigration
{
	protected void SeedInventoryTemplates(params InventoryTemplateSeed[] templates)
	{
		ArgumentNullException.ThrowIfNull(templates);

		foreach (InventoryTemplateSeed template in templates)
		{
			ExecuteSql($"""
				INSERT INTO "{InventoryTableNames.InventoryTemplates}" (
					owner_type,
					type,
					slot_count,
					max_weight_grams
				)
				VALUES (
					{template.OwnerType},
					{template.Type},
					{(template.SlotCount is null ? "NULL" : template.SlotCount.Value.ToString(CultureInfo.InvariantCulture))},
					{(template.MaxWeightGrams is null ? "NULL" : template.MaxWeightGrams.Value.ToString(CultureInfo.InvariantCulture))}
				)
				ON CONFLICT (owner_type, type) DO UPDATE SET
					slot_count = EXCLUDED.slot_count,
					max_weight_grams = EXCLUDED.max_weight_grams,
					updated_at = CURRENT_TIMESTAMP;
				""");
		}
	}

	protected void RemoveInventoryTemplates(params InventoryTemplateKey[] templates)
	{
		ArgumentNullException.ThrowIfNull(templates);

		foreach (InventoryTemplateKey template in templates)
		{
			ExecuteSql($"""
				DELETE FROM "{InventoryTableNames.InventoryTemplates}" template
				WHERE template.owner_type = {template.OwnerType}
					AND template.type = {template.Type}
					AND NOT EXISTS (
						SELECT 1
						FROM "{InventoryTableNames.Inventories}" inventory
						WHERE inventory.owner_type = template.owner_type
							AND inventory.type = template.type
					);
				""");
		}
	}

	protected void SeedInventoryItemDefinitions(params InventoryItemDefinitionSeed[] definitions)
	{
		ArgumentNullException.ThrowIfNull(definitions);

		foreach (InventoryItemDefinitionSeed definition in definitions)
		{
			ExecuteSql($"""
				INSERT INTO "{InventoryTableNames.InventoryItemDefinitions}" (
					code,
					type,
					unit_weight_grams,
					is_stackable,
					max_stack_quantity
				)
				VALUES (
					{ToSqlLiteral(definition.Code)},
					{definition.Type},
					{definition.UnitWeightGrams.ToString(CultureInfo.InvariantCulture)},
					{(definition.IsStackable ? "TRUE" : "FALSE")},
					{definition.MaxStackQuantity}
				)
				ON CONFLICT (code) DO UPDATE SET
					type = EXCLUDED.type,
					unit_weight_grams = EXCLUDED.unit_weight_grams,
					is_stackable = EXCLUDED.is_stackable,
					max_stack_quantity = EXCLUDED.max_stack_quantity,
					updated_at = CURRENT_TIMESTAMP;
				""");
		}
	}

	protected void RemoveInventoryItemDefinitions(params InventoryItemDefinitionKey[] definitions)
	{
		ArgumentNullException.ThrowIfNull(definitions);

		foreach (InventoryItemDefinitionKey definition in definitions)
		{
			ExecuteSql($"""
				DELETE FROM "{InventoryTableNames.InventoryItemDefinitions}" definition
				WHERE definition.code = {ToSqlLiteral(definition.Code)}
					AND NOT EXISTS (
						SELECT 1
						FROM "{InventoryTableNames.InventoryItemInstances}" item
						WHERE item.definition_id = definition.id
					);
				""");
		}
	}
}

public readonly record struct InventoryTemplateSeed(
	short OwnerType,
	short Type,
	int? SlotCount,
	long? MaxWeightGrams);

public readonly record struct InventoryTemplateKey(
	short OwnerType,
	short Type);

public readonly record struct InventoryItemDefinitionSeed(
	string Code,
	short Type,
	long UnitWeightGrams,
	bool IsStackable,
	long MaxStackQuantity);

public readonly record struct InventoryItemDefinitionKey(string Code);
