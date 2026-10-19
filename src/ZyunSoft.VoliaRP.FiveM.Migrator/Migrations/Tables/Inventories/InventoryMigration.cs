namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

/// <summary>Базова міграція з допоміжними операціями для таблиць інвентаря.</summary>
public abstract class InventoryMigration : DatabaseMigration
{
	/// <summary>Додає шаблон предмета інвентаря, не змінюючи вже зареєстрований шаблон.</summary>
	protected void EnsureInventoryItemTemplate(string code, long weightGrams, int maximumStackSize)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);
		ArgumentOutOfRangeException.ThrowIfNegative(weightGrams);
		ArgumentOutOfRangeException.ThrowIfNegativeOrZero(maximumStackSize);

		ExecuteSql($"""
			INSERT INTO {InventoryTableNames.ItemTemplates} (code, weight_grams, maximum_stack_size)
			VALUES ({ToSqlLiteral(code)}, {weightGrams}, {maximumStackSize})
			ON CONFLICT (code) DO NOTHING;
			""");
	}
}
