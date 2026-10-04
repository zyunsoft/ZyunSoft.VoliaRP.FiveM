using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює шаблони інвентарів користувача.
/// </summary>
[Migration(202609060100)]
public sealed class CreateUserInventoriesMigration : InventoryMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		SeedInventoryTemplates(
			new InventoryTemplateSeed(
				InventoryCodeValues.User.OwnerType,
				InventoryCodeValues.User.Inventories.Primary,
				64,
				null));
	}

	/// <inheritdoc />
	public override void Down()
	{
		RemoveInventoryTemplates(
			new InventoryTemplateKey(
				InventoryCodeValues.User.OwnerType,
				InventoryCodeValues.User.Inventories.Primary));
	}
}
