using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

/// <summary>
/// Redis-кеш персонажів за ідентифікатором екземпляра предмета.
/// </summary>
internal sealed class CharacterCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CharacterModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "characters:item-instance:";

	internal Task<CharacterModel?> FindAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeKey(itemInstanceId), cancellationToken);
	}

	internal Task StoreAsync(
		CharacterModel model,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);

		return StoreModelAsync(model, cancellationToken: cancellationToken);
	}

	protected override string GetModelKey(CharacterModel model)
	{
		return ComposeKey(new ItemInstanceId(model.ItemInstanceId));
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeKey(ItemInstanceId itemInstanceId)
	{
		return ComposeKey(KeyPrefix)
			+ itemInstanceId.Value.ToString(CultureInfo.InvariantCulture);
	}
}
