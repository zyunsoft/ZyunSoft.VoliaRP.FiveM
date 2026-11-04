using System.Reflection;
using System.Text.Json;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

static void Check(bool condition, string message) { if (!condition) throw new InvalidOperationException(message); }
// The outfit has no backpack slot; equipment owns both storage and appearance.
Check(ClothingOutfit.SlotTypes.Count == 14 && !ClothingOutfit.SlotTypes.Contains(ClothingType.Backpack),
    "Backpacks must not be exposed as outfit slots");
var outfitWithoutBackpack = new ClothingOutfit();
var backpackAsClothing = new Clothing(new ClothingDefinition(
    new InventoryItemTemplate(new CatalogCode("test.backpack"), new InventoryWeight(100), 1),
    ClothingType.Backpack, ClothingGender.Unisex));
try
{
    outfitWithoutBackpack.PlaceItem(backpackAsClothing);
    throw new InvalidOperationException("Outfit accepted backpack clothing");
}
catch (ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions.InventorySlotUnavailableException) { }
Check(outfitWithoutBackpack.GetItems().Count == 0, "Rejected backpack must not mutate the outfit");

// Every declared slot accepts its matching item, while unknown slots stay closed.
foreach (ClothingType slotType in ClothingOutfit.SlotTypes)
{
    var item = new Clothing(new ClothingDefinition(
        new InventoryItemTemplate(new CatalogCode($"test.outfit.{(int)slotType}"), new InventoryWeight(100), 1),
        slotType, ClothingGender.Unisex));
    outfitWithoutBackpack.PlaceItem(item);
    Check(ReferenceEquals(outfitWithoutBackpack.GetItem(slotType), item), "Declared outfit slot must accept its item");
}
Check(outfitWithoutBackpack.GetItems().Count == 14, "Every declared outfit slot must be usable");
try
{
    outfitWithoutBackpack.PlaceItem(99, backpackAsClothing);
    throw new InvalidOperationException("Outfit accepted an unknown slot");
}
catch (ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions.InventorySlotUnavailableException) { }

DomainExceptionChecks.Run();
await DamageHistoryChecks.RunAsync();
if(args.Contains("--schema-database-check"))await SchemaChecks.RunAsync();
RouteBindingChecks.Run();
await SynchronizationChecks.RunAsync();
await PositionChecks.RunAsync(args.Contains("--position-database-check"));
foreach (string valid in new[] { "Тарас", "Леся", "Лук’ян", "Марія-Анна", "Ґалаґан", "Ілля", "Ївга", "Єва" })
    Check(new CharacterName(valid, "Шевченко").FirstName == valid, "Ukrainian names must be accepted");
foreach (string invalid in new[] { "Taras", "Ъван", "Ёва", "Эва", "Ыва", "Іван1", "-Іван", "Іван-", "Іван--Петро", "Іван Петро", new string('а', 65) })
{
    try { _ = new CharacterName(invalid, "Шевченко"); throw new InvalidOperationException("Invalid first name accepted: " + invalid); }
    catch (CharacterNameInvalidException) { }
    try { _ = new CharacterName("Тарас", invalid); throw new InvalidOperationException("Invalid last name accepted: " + invalid); }
    catch (CharacterNameInvalidException) { }
}
var now = DateTimeOffset.UtcNow;
// Створення користувача належить його функціональному модулю; рефлексія використовується лише для підготовки тестових даних.
var data = (UserData)Activator.CreateInstance(typeof(UserData), BindingFlags.Instance | BindingFlags.NonPublic,
	null, ["test-fivem", "test-license", "test-discord", now, now, new Dictionary<string, JsonElement>(StringComparer.Ordinal)], null)!;
var user = (User)Activator.CreateInstance(typeof(User), BindingFlags.Instance | BindingFlags.NonPublic,
    null, [data], null)!;
var (character, _) = Character.Create(CharacterName.DefaultFor(CharacterGender.Male), CharacterGender.Male,
    new ClothingOutfit(ClothingOutfitName.Default), now);
var creationOrigin = character.Settings["creationPosition"].Deserialize<CharacterPosition>();
Check(creationOrigin == CharacterPosition.Default, "Creation origin must be persisted using the existing character settings");
character.UpdatePosition(new CharacterPosition(10, 20, 30, 90), now);
Check(character.Settings["creationPosition"].Deserialize<CharacterPosition>() == creationOrigin,
    "Position synchronization must not overwrite the creation origin");
var originDto = new CharacterModel { Settings = character.Settings, PositionX = 10 };
Check(originDto.CreationPosition == creationOrigin, "Recovery DTO must use the immutable creation origin");
Check(new CharacterModel().CreationPosition == CharacterPosition.Default, "Legacy characters share the service-defined creation origin");
try
{
    _ = new ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdateSetting.UpdateSettingUseCase(new Repository(), TimeProvider.System)
        .ExecuteAsync(character, SettingName.Parse(Character.CreationPositionSettingName, null), JsonSerializer.SerializeToElement(CharacterPosition.Default));
    throw new InvalidOperationException("The generic settings endpoint must not overwrite the creation origin");
}
catch (ArgumentException) { }

Check(character.Appearances.HeadShapeMix.Value == 0.5 && character.Appearances.HeadSkinMix.Value == 0.5, "Male defaults must be balanced with linked skin inheritance");
user.AddCharacter(User.FirstCharacterSlot, character);
var repository = new Repository { Character = character };
var saveAppearance = new CharacterAppearanceSaveUseCase(repository, new Transaction(), TimeProvider.System);
var changeGender = new CharacterGenderChangeUseCase(repository, new Transaction(), TimeProvider.System);
var clothingRepository = new ClothingRepository();
var outfitRepository = new OutfitRepository();
var grant = new StarterOutfitGrantOperation(clothingRepository, outfitRepository);
var completeCreation = new CharacterCreationCompleteUseCase(repository, new Transaction(), TimeProvider.System, grant);
var appearance = CharacterAppearances.DefaultFor(CharacterGender.Female);
await saveAppearance.ExecuteAsync(user, character.Id, CharacterGender.Male, appearance, default);
Check(character.Appearances == appearance && character.Status == CharacterStatus.Creating, "Autosave must preserve Creating status");
Check(character.Name == CharacterName.DefaultFor(CharacterGender.Male), "Autosave must not change the name");
await changeGender.ExecuteAsync(user, character.Id, CharacterGender.Male, default);
Check(character.Appearances == appearance, "The same gender must retain the saved appearance");
character.Rename(new CharacterName("Іван", "Коваленко"), now);
await changeGender.ExecuteAsync(user, character.Id, CharacterGender.Female, default);
Check(character.Name == CharacterName.DefaultFor(CharacterGender.Female), "Changing gender must reset the name to the new gender default");
Check(character.Appearances == CharacterAppearances.DefaultFor(CharacterGender.Female), "A changed gender must reset the appearance");
try { await saveAppearance.ExecuteAsync(user, character.Id, CharacterGender.Male, appearance, default); throw new InvalidOperationException("Stale gender accepted"); }
catch (CharacterGenderInvalidException) { }
try { await saveAppearance.ExecuteAsync(user, Guid.NewGuid(), CharacterGender.Female, appearance, default); throw new InvalidOperationException("Foreign character accepted"); }
catch (UserAccessDeniedException) { }
try { await changeGender.ExecuteAsync(user, Guid.NewGuid(), CharacterGender.Female, default); throw new InvalidOperationException("Foreign character gender change accepted"); }
catch (UserAccessDeniedException) { }
try { await completeCreation.ExecuteAsync(user, Guid.NewGuid(), Guid.NewGuid(), CharacterGender.Female, appearance, new CharacterName("Марія", "Коваленко"), character.DateOfBirth.Value); throw new InvalidOperationException("Foreign character completion accepted"); }
catch (UserAccessDeniedException) { }
await completeCreation.ExecuteAsync(user, character.Id, Guid.NewGuid(), CharacterGender.Female, appearance, new CharacterName("Марія", "Коваленко"), character.DateOfBirth.Value, "female.2");
Check(character.GetOutfit().GetItems().Count == 5 && clothingRepository.Items.Count == 5, "Completion must create real clothing items in the active outfit");
Check(character.GetOutfit().GetItem(ClothingType.Top)!.Code.Value == "starter.female.urban.top", "The chosen gender-specific preset must be issued");
Check(outfitRepository.Changes == 5, "Each granted item must have an inventory operation");
Check(character.Status == CharacterStatus.Ready && character.Name.FirstName == "Марія", "Completion must save the explicit name and mark the character ready");
var issuedIds = character.GetOutfit().GetItems().Select(item => item.Id).ToArray();
await completeCreation.ExecuteAsync(user, character.Id, Guid.NewGuid(), CharacterGender.Female, appearance, new CharacterName("Марія", "Коваленко"), character.DateOfBirth.Value);
Check(character.GetOutfit().GetItems().Select(item => item.Id).SequenceEqual(issuedIds), "Editing or repeating completion must not issue duplicate items");
Check(clothingRepository.Items.Count == 5, "Repeated completion must not create additional clothing");
// Reopening a clothed character for creation must preserve inventory and skip the preset entirely.
var reopenCreation = new ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ReopenCreation.CharacterCreationReopenUseCase(repository, new Transaction(), TimeProvider.System);
var reopenId = Guid.NewGuid();
try { await reopenCreation.ExecuteAsync(user, Guid.NewGuid(), Guid.NewGuid()); throw new InvalidOperationException("Foreign recreation accepted"); }
catch (UserAccessDeniedException) { }
await reopenCreation.ExecuteAsync(user, character.Id, reopenId);
await completeCreation.ExecuteAsync(user, character.Id, Guid.NewGuid(), CharacterGender.Female, appearance, new CharacterName("Марія", "Коваленко"), character.DateOfBirth.Value, "invalid-preset-must-be-ignored");
Check(character.Status == CharacterStatus.Ready && character.GetOutfit().GetItems().Select(item => item.Id).SequenceEqual(issuedIds), "A recreated clothed character preserves all item instances");
Check(clothingRepository.Items.Count == 5, "Existing clothing prevents starter grants");
int savesAfterRecreation=repository.Saves;
await reopenCreation.ExecuteAsync(user,character.Id,reopenId);
Check(character.Status==CharacterStatus.Ready && repository.Saves==savesAfterRecreation,"A delayed reopen replay cannot undo completed creation");
var commandId = Guid.NewGuid();
await completeCreation.ExecuteAsync(user, character.Id, commandId, CharacterGender.Female, appearance, new CharacterName("Марія", "Коваленко"), character.DateOfBirth.Value);
character.Rename(new CharacterName("Леся", "Українка"), now);
int beforeReplay = repository.Saves;
await completeCreation.ExecuteAsync(user, character.Id, commandId, CharacterGender.Female, appearance, new CharacterName("Марія", "Коваленко"), character.DateOfBirth.Value);
Check(repository.Saves == beforeReplay && character.Name.FirstName == "Леся", "A replayed command must retain newer edits without saving or granting again");
try { await completeCreation.ExecuteAsync(user, character.Id, commandId, CharacterGender.Female, appearance, new CharacterName("Ганна", "Коваленко"), character.DateOfBirth.Value); throw new InvalidOperationException("Command identity reused for different input"); }
catch (CharacterCreationCommandInvalidException) { }
foreach (var sex in new[] {CharacterGender.Male, CharacterGender.Female})
{
    foreach (int option in new[] {1,2,3})
    {
        var (candidate, _) = Character.Create(CharacterName.DefaultFor(sex), sex, new ClothingOutfit(), now);
        string code = $"{(sex == CharacterGender.Male ? "male" : "female")}.{option}";
        await grant.ExecuteAsync(candidate, user.Id, code, default);
        Check(candidate.GetOutfit().GetItems().Count == 5, "Every preset must contain five actual items");
    }
}
var (invalidCandidate, _) = Character.Create(CharacterName.DefaultFor(CharacterGender.Male), CharacterGender.Male, new ClothingOutfit(), now);
try { await grant.ExecuteAsync(invalidCandidate, user.Id, "female.1", default); throw new InvalidOperationException("Wrong gender outfit accepted"); }
catch (CharacterStarterOutfitInvalidException) { }
Check(invalidCandidate.GetOutfit().GetItems().Count == 0, "Rejected outfits must not grant anything");
var fromDomain = typeof(CharacterModel).GetMethod("FromDomain", BindingFlags.Static | BindingFlags.NonPublic, [typeof(Character)])!;
var model = (CharacterModel)fromDomain.Invoke(null, [character])!;
var mapped = (CharacterAppearances)typeof(CharacterAppearanceModel).GetMethod("ToAppearances", BindingFlags.Instance | BindingFlags.NonPublic)!.Invoke(model, null)!;
Check(mapped.HeadShapeFirstId == appearance.HeadShapeFirstId && mapped.Hair == appearance.Hair && mapped.EyeColor == appearance.EyeColor,
    "The shared appearance model must preserve saved values");
Check(repository.Saves == 8, "Rejected requests must not be saved");
Console.WriteLine("PASS: HTTP route binding, service ownership, appearance mapping, name isolation, same-gender preservation, gender reset, stale-gender rejection, completion");

sealed class Transaction : IUnitOfWork
{
    public Task ExecuteAsync(Func<CancellationToken, Task> operation, CancellationToken cancellationToken = default) => operation(cancellationToken);
    public Task<T> ExecuteAsync<T>(Func<CancellationToken, Task<T>> operation, CancellationToken cancellationToken = default) => operation(cancellationToken);
}
class Repository : ICharacterRepository
{
    public Character? Character { get; set; }
    private readonly Dictionary<(Guid, Guid), string> commands = [];
    public Task<string?> FindCreationCommandAsync(Guid characterId, Guid operationId, CancellationToken cancellationToken = default)
        => Task.FromResult(commands.GetValueOrDefault((characterId, operationId)));
    public Task RecordCreationCommandAsync(Guid characterId, Guid operationId, string fingerprint, CancellationToken cancellationToken = default)
    { commands.Add((characterId, operationId), fingerprint); return Task.CompletedTask; }
    public int LockedReads { get; private set; }
    public Task<Character?> FindByIdForUpdateAsync(Guid id, CancellationToken cancellationToken = default) { LockedReads++; return Task.FromResult(Character?.Id == id ? Character : null); }
    public int Saves { get; private set; }
    public virtual Task SaveVitalsAsync(IReadOnlyList<ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.CharacterVitalsUpdate> updates, CancellationToken cancellationToken) => throw new NotSupportedException();
    public virtual Task SaveSessionsAsync(IReadOnlyList<ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.CharacterSessionUpdate> updates, CancellationToken cancellationToken) => throw new NotSupportedException();
    public virtual Task<IReadOnlyList<Guid>> SavePositionsAsync(IReadOnlyList<ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.CharacterPositionUpdate> positions, DateTimeOffset now, CancellationToken cancellationToken = default) => throw new NotSupportedException();
    public Task<Dictionary<string, JsonElement>?> UpdateSettingAsync(Guid characterId, SettingName settingName, string valueJson, DateTimeOffset now, CancellationToken cancellationToken = default) => throw new NotSupportedException();
    public Task SaveAsync(Character character, CancellationToken cancellationToken = default) { Saves++; return Task.CompletedTask; }
    public Task<Character?> FindByIdAsync(Guid id, CancellationToken cancellationToken = default) => throw new NotSupportedException();
    public Task CreateAsync(Character character, CancellationToken cancellationToken = default) => throw new NotSupportedException();
    public Task SaveInventoryAsync(Character character, IReadOnlyCollection<Inventory> inventories, InventoryOperationContext context,
        IReadOnlyCollection<InventoryOperationItemChange> changes, CancellationToken cancellationToken = default) => throw new NotSupportedException();
}

sealed class ClothingRepository : IClothingRepository
{
    public List<Clothing> Items {get;} = [];
    public Task<ClothingDefinition?> FindDefinitionAsync(CatalogCode code, CancellationToken cancellationToken = default)
    {
        using var catalog = JsonDocument.Parse(File.ReadAllText("txData/server/resources/volia/shared/player/starter-outfits.json"));
        var item = catalog.RootElement.GetProperty("items").EnumerateArray().Single(item => item.GetProperty("code").GetString() == code.Value);
        ClothingGender gender = item.GetProperty("model").GetString() == "mp_f_freemode_01"
            ? ClothingGender.Female
            : ClothingGender.Male;
        return Task.FromResult<ClothingDefinition?>(new(new InventoryItemTemplate(code, new InventoryWeight(item.GetProperty("weightGrams").GetInt64()), 1), (ClothingType)item.GetProperty("type").GetInt32(), gender));
    }
    public Task SaveAsync(Clothing item, CancellationToken cancellationToken = default) { Items.Add(item); return Task.CompletedTask; }
    public Task<Clothing?> FindByIdAsync(Guid id, int quantity, CancellationToken cancellationToken = default) => throw new NotSupportedException();
    public Task SaveInventoryAsync(Inventory inventory, InventoryOperationContext context, IReadOnlyCollection<InventoryOperationItemChange> changes, CancellationToken cancellationToken = default) => throw new NotSupportedException();
}
sealed class OutfitRepository : IClothingOutfitRepository
{
    public int Changes { get; private set; }
    public Task<ClothingOutfit?> FindByIdAsync(Guid id, CancellationToken cancellationToken = default) => throw new NotSupportedException();
    public Task SaveAsync(ClothingOutfit outfit, CancellationToken cancellationToken = default) => Task.CompletedTask;
    public Task SaveInventoryAsync(Inventory inventory, InventoryOperationContext context, IReadOnlyCollection<InventoryOperationItemChange> changes, CancellationToken cancellationToken = default) { Changes += changes.Count; return Task.CompletedTask; }
}
