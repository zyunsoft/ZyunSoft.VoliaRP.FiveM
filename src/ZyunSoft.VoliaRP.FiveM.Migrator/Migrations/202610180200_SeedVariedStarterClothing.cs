using System.Text.Json;
using FluentMigrator;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Реєструє шаблони реальних предметів стартового одягу зі спільного каталогу.</summary>
[Migration(202610180200)]
public sealed class SeedVariedStarterClothingMigration : DatabaseMigration
{
	public override void Up()
	{
		using Stream stream = typeof(SeedVariedStarterClothingMigration).Assembly.GetManifestResourceStream("Volia.StarterClothing.Varied.json")!;
		using JsonDocument catalog = JsonDocument.Parse(stream);
		foreach (JsonElement item in catalog.RootElement.EnumerateArray())
		{
			string code = ToSqlLiteral(item.GetProperty("code").GetString()!);
			long weight = item.GetProperty("weightGrams").GetInt64();
			int type = item.GetProperty("type").GetInt32();
			ExecuteSql($"""
				INSERT INTO inventory_item_templates (code, weight_grams, maximum_stack_size)
				VALUES ({code}, {weight}, 1) ON CONFLICT (code) DO NOTHING;
				INSERT INTO clothing_item_templates (code, clothing_type) VALUES ({code}, {type}) ON CONFLICT (code) DO NOTHING;
				""");
		}
	}
	public override void Down()
	{
		// Issued items keep referencing these templates; rollback must not destroy players' possessions.
	}
}
