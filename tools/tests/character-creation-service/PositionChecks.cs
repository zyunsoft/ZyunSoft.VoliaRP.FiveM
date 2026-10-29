using System.Reflection;
using System.Text.Json;
using Dapper;
using Npgsql;
using Microsoft.Extensions.Logging.Abstractions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

internal static class PositionChecks
{
    internal static async Task RunAsync(bool database)
    {
        var repository = new PositionRepository();
        var useCase = new CharacterPositionsSynchronizeUseCase(repository, TimeProvider.System);
        long observedAt = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
        var first = new CharacterPositionUpdate(Guid.NewGuid(), new(1, 2, -3, 359), observedAt);
        if ((await useCase.ExecuteAsync([])).Count != 0 || repository.Calls != 0) throw new InvalidOperationException("Empty batches must not write");
        await useCase.ExecuteAsync([first, new(Guid.NewGuid(), new(4, 5, 6, 0), observedAt)]);
        if (repository.Calls != 1 || repository.Count != 2) throw new InvalidOperationException("A batch must be saved with one repository call");
        foreach (var invalid in new CharacterPositionUpdate[][] { [first, first], [new(Guid.Empty, first.Position, observedAt)], Enumerable.Repeat(first, 4097).ToArray(), [first with { ObservedAtUnixMilliseconds = 0 }], [first with { ObservedAtUnixMilliseconds = observedAt + 120000 }] })
        {
            try { await useCase.ExecuteAsync(invalid); throw new InvalidOperationException("Invalid batch accepted"); }
            catch (CharacterPositionInvalidException) { }
        }
        foreach (double invalid in new[] {double.NaN, double.PositiveInfinity, double.NegativeInfinity})
        {
            try { _ = new CharacterPosition(invalid, 1, 2, 0); throw new InvalidOperationException("Non-finite coordinate accepted"); }
            catch (CharacterPositionInvalidException) { }
        }
        if (!database) return;
        string connectionString = Environment.GetEnvironmentVariable("ConnectionStrings__Postgres") ?? throw new InvalidOperationException("Database connection not configured");
        await using var dataSource = NpgsqlDataSource.Create(connectionString);
        var transaction = new PostgreSqlTransaction(dataSource, NullLogger<PostgreSqlTransaction>.Instance);
        var assembly = typeof(Character).Assembly;
        Type characterType = assembly.GetType("ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence.CharacterPersistence", true)!;
        var persistence = (ICharacterRepository)Activator.CreateInstance(characterType, [dataSource, transaction, null, null, null, null, null])!;
        string insertSql = (string)characterType.GetField("InsertSql", BindingFlags.NonPublic | BindingFlags.Static)!.GetRawConstantValue()!;
        var map = typeof(CharacterModel).GetMethod("FromDomain", BindingFlags.NonPublic | BindingFlags.Static, [typeof(Character)])!;
        await CreationConcurrencyChecks.RunAsync(dataSource, characterType);
        await transaction.ExecuteAsync(async token =>
        {
            var connection = transaction.Connection!;
            await connection.ExecuteAsync("CREATE TEMP TABLE characters (LIKE public.characters INCLUDING DEFAULTS) ON COMMIT DROP;", transaction: transaction.Transaction);
            var (ready, _) = Character.Create(CharacterName.DefaultFor(CharacterGender.Male), CharacterGender.Male, new ClothingOutfit(), DateTimeOffset.UtcNow);
            ready.CompleteCreation(DateTimeOffset.UtcNow);
            using var settings = JsonDocument.Parse("true");
            ready.Settings["appearance-save-regression"] = settings.RootElement.Clone();
            var (creating, _) = Character.Create(CharacterName.DefaultFor(CharacterGender.Female), CharacterGender.Female, new ClothingOutfit(), DateTimeOffset.UtcNow);
            var stale = (CharacterModel)map.Invoke(null, [ready])!;
            stale.SettingsJson = JsonSerializer.Serialize(stale.Settings);
            await connection.ExecuteAsync(insertSql, stale, transaction.Transaction);
            var creatingModel = (CharacterModel)map.Invoke(null, [creating])!;
            creatingModel.SettingsJson = JsonSerializer.Serialize(creatingModel.Settings);
            await connection.ExecuteAsync(insertSql, creatingModel, transaction.Transaction);
            await connection.ExecuteAsync("CREATE TEMP TABLE character_creation_commands (character_id uuid, operation_id uuid, fingerprint text, PRIMARY KEY(character_id,operation_id)) ON COMMIT DROP;", transaction: transaction.Transaction);
            var commandId = Guid.NewGuid();
            await persistence.RecordCreationCommandAsync(ready.Id, commandId, "fingerprint", token);
            if (await persistence.FindCreationCommandAsync(ready.Id, commandId, token) != "fingerprint") throw new InvalidOperationException("Command receipts must be readable in the same transaction");
            await connection.ExecuteAsync("SAVEPOINT command_rollback", transaction: transaction.Transaction);
            var rolledBackCommand = Guid.NewGuid();
            await persistence.RecordCreationCommandAsync(ready.Id, rolledBackCommand, "rollback", token);
            await connection.ExecuteAsync("ROLLBACK TO SAVEPOINT command_rollback", transaction: transaction.Transaction);
            if (await persistence.FindCreationCommandAsync(ready.Id, rolledBackCommand, token) is not null) throw new InvalidOperationException("Rolled back mutations cannot leave a completed command receipt");
            var savedIds = await persistence.SavePositionsAsync([new(ready.Id, new(10,20,30,45), observedAt), new(creating.Id, new(11,22,33,44), observedAt), new(Guid.NewGuid(), new(1,1,1,1), observedAt)], DateTimeOffset.UtcNow, token);
            if (savedIds.Count != 1 || savedIds[0] != ready.Id) throw new InvalidOperationException("Only existing Ready characters may be updated");
            var newer = await persistence.SavePositionsAsync([new(ready.Id, new(11,20,30,45), observedAt + 1)], DateTimeOffset.UtcNow, token);
            if (newer.Count != 1 || newer[0] != ready.Id) throw new InvalidOperationException("A newer observation must be accepted");
            var late = await persistence.SavePositionsAsync([new(ready.Id, new(999,999,999,90), observedAt - 1)], DateTimeOffset.UtcNow, token);
            if (late.Count != 0) throw new InvalidOperationException("Late packets must not overwrite newer coordinates");
            var repeated = await persistence.SavePositionsAsync([new(ready.Id, new(999,999,999,90), observedAt + 1)], DateTimeOffset.UtcNow, token);
            if (repeated.Count != 0) throw new InvalidOperationException("Retries must not overwrite an already accepted observation");
            using var injuryDocument = JsonDocument.Parse("""{"history":[],"sequence":1,"version":3,"episode":{"id":"episode","phase":"knocked","startedAt":1800000000000,"deadline":1800000120000,"knockHealth":37,"cause":{"category":"vehicle"}}}""");
            var knocked = new CharacterVitalState(1, injuryDocument.RootElement);
            await persistence.SaveVitalsAsync([new(ready.Id, observedAt, knocked)], token);
            await persistence.SaveVitalsAsync([new(ready.Id, observedAt - 1, CharacterVitalState.Healthy)], token);
            await persistence.SaveVitalsAsync([new(ready.Id, observedAt, CharacterVitalState.Healthy)], token);
            var storedVitals = await connection.QuerySingleAsync<(double Health, bool Knocked, long Observed)>("SELECT health_percent,is_knocked,state_observed_at FROM characters WHERE item_id=@Id", new { ready.Id }, transaction.Transaction);
            if (storedVitals.Health != 1 || !storedVitals.Knocked || storedVitals.Observed != observedAt) throw new InvalidOperationException("Old/repeated state packets must not heal a knocked character");
            await connection.ExecuteAsync("CREATE TEMP TABLE character_sessions (LIKE public.character_sessions INCLUDING ALL) ON COMMIT DROP", transaction: transaction.Transaction);
            var session = new CharacterSessionUpdate(ready.Id, "test-session", "test-server", 42, observedAt, observedAt + 50, null);
            await persistence.SaveSessionsAsync([session], token);
            await persistence.SaveSessionsAsync([session with { LastSeenAt = observedAt + 100, EndedAt = observedAt + 100 }], token);
            await persistence.SaveSessionsAsync([session], token);
            var sessionState = await connection.QuerySingleAsync<(long Count, long LastSeen, long Ended)>("SELECT count(*),max(last_seen_at),max(ended_at) FROM character_sessions", transaction: transaction.Transaction);
            if (sessionState.Count != 1 || sessionState.LastSeen != observedAt + 100 || sessionState.Ended != observedAt + 100) throw new InvalidOperationException("Session retries must update one interval without reopening it");
            await persistence.SaveAsync(ready, token);
            double x = await connection.QuerySingleAsync<double>("SELECT position_x FROM characters WHERE item_id=@Id", new {ready.Id}, transaction.Transaction);
            if (x != 11) throw new InvalidOperationException("Appearance saves must not roll back a batch position");
            string savedSettingsJson = await connection.QuerySingleAsync<string>("SELECT settings::text FROM characters WHERE item_id=@Id", new {ready.Id}, transaction.Transaction);
            using var savedSettings = JsonDocument.Parse(savedSettingsJson);
            if (!savedSettings.RootElement.GetProperty("appearance-save-regression").GetBoolean())
                throw new InvalidOperationException("Appearance saves must preserve character settings");
            string findSql = (string)characterType.GetField("FindSql", BindingFlags.NonPublic | BindingFlags.Static)!.GetRawConstantValue()!;
            var current = await connection.QuerySingleAsync<CharacterModel>(findSql, new {ready.Id}, transaction.Transaction);
            if (current.PositionX != 11 || current.FirstName != stale.FirstName || current.HealthPercent != 1 || !current.IsKnocked)
                throw new InvalidOperationException("A complete character read must include the latest saved position");
            var restoredDomain = (Character)typeof(CharacterModel).GetMethod("ToDomain", BindingFlags.NonPublic | BindingFlags.Instance)!.Invoke(current, null)!;
            if (!restoredDomain.VitalState.IsKnocked || restoredDomain.VitalState.HealthPercent != 1 || restoredDomain.VitalState.InjuryState!.Value.GetProperty("episode").GetProperty("knockHealth").GetInt32()!=37)
                throw new InvalidOperationException("Character domain hydration must preserve full knock parameters");
            ready.UpdatePosition(new CharacterPosition(stale.PositionX + 20, stale.PositionY, stale.PositionZ, stale.PositionHeading), DateTimeOffset.UtcNow);
            await persistence.SaveAsync(ready, token);
            x = await connection.QuerySingleAsync<double>("SELECT position_x FROM characters WHERE item_id=@Id", new {ready.Id}, transaction.Transaction);
            if (x != stale.PositionX + 20) throw new InvalidOperationException("An explicit domain position change must remain supported");
            var beforeTeleport = await persistence.SavePositionsAsync([new(ready.Id, new(999,999,999,90), observedAt - 1)], DateTimeOffset.UtcNow, token);
            if (beforeTeleport.Count != 0) throw new InvalidOperationException("A late packet must not undo an explicit position change");
            await persistence.SaveAsync(creating, token);
        });
        Console.WriteLine("PASS: PostgreSQL batch updates, confirmed IDs, late/repeated packet rejection, Ready-only filtering, appearance saves with settings, explicit position updates (temporary tables only)");
    }
    private sealed class PositionRepository : Repository
    {
        public int Calls, Count;
        public override Task<IReadOnlyList<Guid>> SavePositionsAsync(IReadOnlyList<CharacterPositionUpdate> positions, DateTimeOffset now, CancellationToken cancellationToken = default)
        { Calls++; Count = positions.Count; return Task.FromResult<IReadOnlyList<Guid>>(positions.Select(item => item.CharacterId).ToArray()); }
    }
}
