using FluentMigrator;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює журнал подій Service та стан їх доставки FiveM-серверам.
/// </summary>
[Migration(202608010100)]
public sealed class CreateServiceEvents : Migration
{
	/// <inheritdoc />
	public override void Up()
	{
		if (!Schema.Table("service_events").Exists())
		{
			_ = Create.Table("service_events")
				.WithColumn("id").AsGuid().PrimaryKey()
				.WithColumn("type").AsString(256).NotNullable()
				.WithColumn("version").AsInt32().NotNullable()
				.WithColumn("payload").AsCustom("jsonb").NotNullable()
				.WithColumn("occurred_at").AsDateTimeOffset().NotNullable()
				.WithColumn("expires_at").AsDateTimeOffset().Nullable();

			_ = Create.Index("ix_service_events_type_occurred_at")
				.OnTable("service_events")
				.OnColumn("type").Ascending()
				.OnColumn("occurred_at").Ascending();
		}

		if (!Schema.Table("service_event_deliveries").Exists())
		{
			_ = Create.Table("service_event_deliveries")
				.WithColumn("event_id").AsGuid().NotNullable()
				.WithColumn("consumer_id").AsString(128).NotNullable()
				.WithColumn("status").AsString(32).NotNullable()
				.WithColumn("lease_until").AsDateTimeOffset().Nullable()
				.WithColumn("attempt_count").AsInt32().NotNullable().WithDefaultValue(0)
				.WithColumn("acknowledged_at").AsDateTimeOffset().Nullable();

			_ = Create.PrimaryKey("pk_service_event_deliveries")
				.OnTable("service_event_deliveries")
				.Columns("event_id", "consumer_id");

			_ = Create.Index("ix_service_event_deliveries_poll")
				.OnTable("service_event_deliveries")
				.OnColumn("consumer_id").Ascending()
				.OnColumn("status").Ascending()
				.OnColumn("lease_until").Ascending();
		}
	}

	/// <inheritdoc />
	public override void Down()
	{
		if (Schema.Table("service_event_deliveries").Exists())
		{
			_ = Delete.Table("service_event_deliveries");
		}

		if (Schema.Table("service_events").Exists())
		{
			_ = Delete.Table("service_events");
		}
	}
}
