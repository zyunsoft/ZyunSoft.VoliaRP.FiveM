using FluentMigrator;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;

/// <summary>
/// Базова міграція зі спільними операціями роботи зі схемою.
/// </summary>
public abstract class DatabaseMigration : Migration
{
	protected void DeleteTableIfExists(string tableName)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(tableName);

		if (Schema.Table(tableName).Exists())
		{
			_ = Delete.Table(tableName);
		}
	}

	protected void ExecuteSql(string sql)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(sql);

		Execute.Sql(sql);
	}

	protected void CreateForeignKeyIfMissing(
		string name,
		string fromTable,
		string[] foreignColumns,
		string toTable,
		string[] primaryColumns)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(name);
		ArgumentException.ThrowIfNullOrWhiteSpace(fromTable);
		ArgumentNullException.ThrowIfNull(foreignColumns);
		ArgumentException.ThrowIfNullOrWhiteSpace(toTable);
		ArgumentNullException.ThrowIfNull(primaryColumns);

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

	protected static string ToSqlLiteral(string value)
	{
		ArgumentNullException.ThrowIfNull(value);

		return $"'{value.Replace("'", "''", StringComparison.Ordinal)}'";
	}
}
