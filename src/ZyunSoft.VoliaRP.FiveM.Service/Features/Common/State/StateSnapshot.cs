using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;

/// <summary>
/// Знімок стану для доставки між сервісом і споживачем стану.
/// </summary>
/// <typeparam name="TIdentifier">Тип ідентифікатора власника стану.</typeparam>
public sealed class StateSnapshot<TIdentifier>
{
	/// <summary>
	/// Область стану, наприклад user або character.
	/// </summary>
	public required string Scope { get; init; }

	/// <summary>
	/// Ідентифікатор власника стану.
	/// </summary>
	public required TIdentifier Id { get; init; }

	/// <summary>
	/// Ревізія стану.
	/// </summary>
	public required long Revision { get; init; }

	/// <summary>
	/// Дані стану.
	/// </summary>
	public required JsonElement State { get; init; }

	/// <summary>
	/// Час останньої зміни стану.
	/// </summary>
	public required DateTimeOffset UpdatedAt { get; init; }
}

/// <summary>
/// Створює знімки стану для доставки споживачу.
/// </summary>
public static class StateSnapshotFactory
{
	/// <summary>
	/// Створює типізований знімок стану.
	/// </summary>
	/// <typeparam name="TIdentifier">Тип ідентифікатора власника стану.</typeparam>
	/// <param name="scope">Область стану.</param>
	/// <param name="id">Ідентифікатор власника стану.</param>
	/// <param name="state">Поточний стан.</param>
	/// <param name="updatedAt">Час останньої зміни стану.</param>
	/// <param name="serializerOptions">Налаштування JSON-серіалізації.</param>
	public static StateSnapshot<TIdentifier> Create<TIdentifier>(
		string scope,
		TIdentifier id,
		State state,
		DateTimeOffset updatedAt,
		JsonSerializerOptions serializerOptions)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(scope);
		ArgumentNullException.ThrowIfNull(state);
		ArgumentNullException.ThrowIfNull(serializerOptions);

		return new StateSnapshot<TIdentifier>
		{
			Scope = scope,
			Id = id,
			Revision = state.Revision,
			State = StateJsonSerializer.SerializeToElement(state, serializerOptions),
			UpdatedAt = updatedAt
		};
	}
}
