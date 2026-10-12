using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Persistence;

/// <summary>
/// Серіалізує дані каталогу одягу та відновлює типізовані значення з persistence JSON.
/// </summary>
internal static class ClothingCatalogJsonSerializer
{
	private static readonly JsonSerializerOptions options = CreateOptions();

	internal static ClothingCatalogOptionDefinition DeserializeOptionDefinition(string json)
	{
		ClothingCatalogOptionDefinitionModel model = JsonSerializer.Deserialize<ClothingCatalogOptionDefinitionModel>(json, options)
			?? throw new JsonException("Збережений опис одягу порожній.");
		return model.ToDomain();
	}

	internal static string SerializeOptionDefinition(ClothingCatalogOptionDefinition definition)
	{
		ArgumentNullException.ThrowIfNull(definition);
		return JsonSerializer.Serialize(ClothingCatalogOptionDefinitionModel.FromDomain(definition), options);
	}

	private static JsonSerializerOptions CreateOptions()
	{
		JsonSerializerOptions serializerOptions = new();
		serializerOptions.Converters.Add(new ClothingCatalogValueConverter<InventoryWeight, long>(
			"Grams",
			static value => value.Grams,
			static value => new InventoryWeight(value)));
		serializerOptions.Converters.Add(new ClothingCatalogValueConverter<ClothingCatalogComponentIndex, int>(
			"Value",
			static value => value.Value,
			static value => new ClothingCatalogComponentIndex(value)));
		serializerOptions.Converters.Add(new ClothingCatalogValueConverter<ClothingCatalogCollectionCode, string>(
			"Value",
			static value => value.Value,
			static value => new ClothingCatalogCollectionCode(value)));
		serializerOptions.Converters.Add(new ClothingCatalogValueConverter<ClothingCatalogFaceFeatureValue, double>(
			"Value",
			static value => value.Value,
			static value => new ClothingCatalogFaceFeatureValue(value)));
		serializerOptions.Converters.Add(new ClothingCatalogValueConverter<ClothingCatalogFactor, double>(
			"Value",
			static value => value.Value,
			static value => new ClothingCatalogFactor(value)));
		serializerOptions.Converters.Add(new ClothingCatalogValueConverter<ClothingCatalogHeritage, short>(
			"Index",
			static value => value.Index,
			static value => new ClothingCatalogHeritage(value)));
		return serializerOptions;
	}

	private sealed class ClothingCatalogValueConverter<TValue, TPrimitive>(
		string propertyName,
		Func<TValue, TPrimitive> getValue,
		Func<TPrimitive, TValue> createValue) : JsonConverter<TValue>
	{
		public override TValue Read(
			ref Utf8JsonReader reader,
			Type typeToConvert,
			JsonSerializerOptions serializerOptions)
		{
			using JsonDocument document = JsonDocument.ParseValue(ref reader);
			JsonElement root = document.RootElement;
			JsonElement value = root.ValueKind == JsonValueKind.Object
				? GetStoredValue(root)
				: root;
			TPrimitive primitive = JsonSerializer.Deserialize<TPrimitive>(
				value.GetRawText(),
				serializerOptions)
				?? throw new JsonException($"Значення '{propertyName}' у каталозі одягу відсутнє.");
			return createValue(primitive);
		}

		public override void Write(
			Utf8JsonWriter writer,
			TValue value,
			JsonSerializerOptions serializerOptions)
		{
			writer.WriteStartObject();
			writer.WritePropertyName(propertyName);
			JsonSerializer.Serialize(writer, getValue(value), serializerOptions);
			writer.WriteEndObject();
		}

		private JsonElement GetStoredValue(JsonElement root)
		{
			if (root.TryGetProperty(propertyName, out JsonElement storedValue))
			{
				return storedValue;
			}

			if (root.TryGetProperty("Value", out storedValue))
			{
				return storedValue;
			}

			throw new JsonException($"Значення '{propertyName}' у каталозі одягу відсутнє.");
		}
	}

	private sealed class ClothingCatalogOptionDefinitionModel
	{
		public ClothingCatalogOptionDefinitionModel()
		{
		}

		public ClothingCatalogComponentIndex Drawable { get; init; }
		public ClothingCatalogComponentIndex Texture { get; init; }
		public ClothingCatalogComponentIndex Palette { get; init; }
		public InventoryWeight Weight { get; init; }
		public IReadOnlyList<ClothingCatalogVariation> Variations { get; init; } = [];
		public IReadOnlyList<ClothingCatalogModifier> Modifiers { get; init; } = [];

		internal ClothingCatalogOptionDefinition ToDomain()
		{
			return new ClothingCatalogOptionDefinition(
				Drawable,
				Texture,
				Palette,
				Weight,
				Variations,
				Modifiers);
		}

		internal static ClothingCatalogOptionDefinitionModel FromDomain(ClothingCatalogOptionDefinition definition)
		{
			ArgumentNullException.ThrowIfNull(definition);
			return new ClothingCatalogOptionDefinitionModel
			{
				Drawable = definition.Drawable,
				Texture = definition.Texture,
				Palette = definition.Palette,
				Weight = definition.Weight,
				Variations = definition.Variations,
				Modifiers = definition.Modifiers
			};
		}
	}
}
