using FluentMigrator.Runner;

using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;

const string connectionStringName = "Postgres";

HostApplicationBuilder builder = Host.CreateApplicationBuilder(args);

var connectionString = builder.Configuration.GetConnectionString(connectionStringName)
	?? throw new InvalidOperationException($"Рядок підключення '{connectionStringName}' не знайдено.");

builder.Services
	.AddFluentMigratorCore()
	.ConfigureRunner(runner => runner
		.AddPostgres()
		.WithGlobalConnectionString(connectionString)
		.ScanIn(typeof(Program).Assembly).For.Migrations())
	.AddLogging(logging => logging.AddFluentMigratorConsole());

using IHost host = builder.Build();
using IServiceScope scope = host.Services.CreateScope();

IMigrationRunner runner = scope.ServiceProvider.GetRequiredService<IMigrationRunner>();

RunMigrations(runner, args);

static void RunMigrations(IMigrationRunner runner, string[] args)
{
	if (args.Length == 0 || string.Equals(args[0], "up", StringComparison.OrdinalIgnoreCase))
	{
		runner.MigrateUp();
		return;
	}

	if (string.Equals(args[0], "down", StringComparison.OrdinalIgnoreCase))
	{
		if (args.Length == 1)
		{
			runner.Rollback(1);
			return;
		}

		if (!long.TryParse(args[1], out var version))
		{
			throw new ArgumentException("Версія міграції має бути числом.", nameof(args));
		}

		runner.MigrateDown(version);
		return;
	}

	throw new ArgumentException("Підтримувані команди: up, down, down <version>.", nameof(args));
}
