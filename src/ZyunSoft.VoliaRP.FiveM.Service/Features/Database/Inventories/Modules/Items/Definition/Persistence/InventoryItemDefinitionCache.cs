using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Persistence;

/// <summary>
/// Кеш каталожних визначень предметів.
/// </summary>
internal sealed class ItemDefinitionCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<ItemDefinitionModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "inventory:item-definitions:v1:id:";

	internal Task<ItemDefinitionModel?> FindByIdAsync(
		long id,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	internal Task<ItemDefinitionModel?> FindByCodeAsync(
		string code,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);

		return GetByAliasAsync(
			ComposeCodeKey(code),
			KeyPrefix,
			cancellationToken);
	}

	internal Task StoreAsync(
		ItemDefinitionModel model,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);
		return StoreModelAsync(model, cancellationToken: cancellationToken);
	}

	internal Task<bool> RemoveAsync(
		long id,
		CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeIdKey(id), cancellationToken);
	}

	protected override string GetModelKey(ItemDefinitionModel model)
	{
		return ComposeIdKey(model.Id);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	protected override string? GetAliasValue(ItemDefinitionModel model)
	{
		return model.Id.ToString(CultureInfo.InvariantCulture);
	}

	protected override IEnumerable<string> GetAliases(ItemDefinitionModel model)
	{
		return [ComposeCodeKey(model.Code)];
	}

	private string ComposeIdKey(long id)
	{
		return ComposeKey(KeyPrefix) + id.ToString(CultureInfo.InvariantCulture);
	}

	private string ComposeCodeKey(string code)
	{
		return ComposeKey($"inventory:item-definitions:v1:code:{Uri.EscapeDataString(code.Trim())}");
	}
}
