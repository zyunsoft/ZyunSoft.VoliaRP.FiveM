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
		if (!Schema.Table(DatabaseTableNames.InventoryTemplates).Exists())
		{
			_ = Create.Table(DatabaseTableNames.InventoryTemplates)
				.WithColumn("owner_type").AsInt16().NotNullable().PrimaryKey()
				.WithColumn("type").AsInt16().NotNullable().PrimaryKey()
				.WithColumn("slot_count").AsInt32().NotNullable()
				.WithColumn("max_weight_grams").AsInt32().Nullable()
				.WithColumn("allow_nested").AsBoolean().NotNullable()
					.WithDefaultValue(false)
				.WithColumn("allow_stacking").AsBoolean().NotNullable()
					.WithDefaultValue(true)
				.WithColumn("is_active").AsBoolean().NotNullable()
					.WithDefaultValue(true)
				.WithColumn("created_at").AsDateTimeOffset().NotNullable()
					.WithDefault(SystemMethods.CurrentUTCDateTime)
				.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
					.WithDefault(SystemMethods.CurrentUTCDateTime);
		}

		if (!Schema.Table(DatabaseTableNames.Inventories).Exists())
		{
			_ = Create.Table(DatabaseTableNames.Inventories)
				.WithColumn("owner_type").AsInt16().NotNullable().PrimaryKey()
				.WithColumn("owner_id").AsInt64().NotNullable().PrimaryKey()
				.WithColumn("type").AsInt16().NotNullable().PrimaryKey()
				.WithColumn("created_at").AsDateTimeOffset().NotNullable()
					.WithDefault(SystemMethods.CurrentUTCDateTime)
				.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
					.WithDefault(SystemMethods.CurrentUTCDateTime);
		}

		if (!Schema.Table(DatabaseTableNames.Inventories)
				.Constraint("fk_inventories_inventory_template")
				.Exists())
		{
			_ = Create.ForeignKey("fk_inventories_inventory_template")
				.FromTable(DatabaseTableNames.Inventories)
				.ForeignColumns("owner_type", "type")
				.ToTable(DatabaseTableNames.InventoryTemplates)
				.PrimaryColumns("owner_type", "type");
		}
	}

	/// <inheritdoc />
	public override void Down()
	{
		if (Schema.Table(DatabaseTableNames.Inventories).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.Inventories);
		}

		if (Schema.Table(DatabaseTableNames.InventoryTemplates).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.InventoryTemplates);
		}
	}
}
