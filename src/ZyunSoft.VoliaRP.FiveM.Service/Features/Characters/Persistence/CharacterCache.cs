using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

/// <summary>
/// Redis-кеш персонажів за ідентифікатором предмета.
/// </summary>
internal sealed class CharacterCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CharacterModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "characters:v7:item:";

	internal Task<CharacterModel?> FindAsync(
		Guid id,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeCharacterKey(id), cancellationToken);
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
		ArgumentNullException.ThrowIfNull(model);
		return ComposeCharacterKey(model.Id);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeCharacterKey(Guid id)
	{
		return ComposeKey($"{KeyPrefix}{id:N}");
	}
}
