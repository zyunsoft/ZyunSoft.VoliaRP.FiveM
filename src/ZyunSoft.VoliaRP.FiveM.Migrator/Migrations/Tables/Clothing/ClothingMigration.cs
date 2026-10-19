using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Clothing;

/// <summary>Базова міграція з допоміжними операціями для таблиць одягу.</summary>
public abstract class ClothingMigration : InventoryMigration
{
	/// <summary>Додає шаблон одягу разом із відповідним шаблоном інвентарного предмета.</summary>
	protected void EnsureClothingItemTemplate(string code, int clothingType, int gender, long weightGrams)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);
		if (clothingType is < 1 or > 15)
		{
			throw new ArgumentOutOfRangeException(nameof(clothingType));
		}
		if (gender is < 0 or > 2)
		{
			throw new ArgumentOutOfRangeException(nameof(gender));
		}
		ArgumentOutOfRangeException.ThrowIfNegative(weightGrams);

		EnsureInventoryItemTemplate(code, weightGrams, maximumStackSize: 1);
		ExecuteSql($"""
			INSERT INTO {ClothingTableNames.ItemTemplates} (code, clothing_type, gender)
			VALUES ({ToSqlLiteral(code)}, {clothingType}, {gender})
			ON CONFLICT (code) DO NOTHING;
			""");
	}
}
