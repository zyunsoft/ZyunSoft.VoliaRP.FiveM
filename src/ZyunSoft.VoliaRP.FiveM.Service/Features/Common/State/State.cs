using System.Collections.ObjectModel;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;

/// <summary>
/// Розширюваний JSON-стан доменного об'єкта.
/// </summary>
public abstract class State
{
	/// <summary>
	/// Початкова ревізія стану.
	/// </summary>
	public const long InitialRevision = 1;

	/// <summary>
	/// Створює стан із набору властивостей.
	/// </summary>
	/// <param name="value">Властивості стану.</param>
	/// <param name="revision">Ревізія стану.</param>
	protected State(
		IReadOnlyDictionary<string, IStateExtension> extensions,
		long revision = InitialRevision)
	{
		ArgumentNullException.ThrowIfNull(extensions);

		if (revision <= 0)
		{
			throw new StateRevisionInvalidException();
		}

		Dictionary<string, IStateExtension> copy = new(StringComparer.Ordinal);
		foreach ((var key, IStateExtension extension) in extensions)
		{
			ArgumentNullException.ThrowIfNull(extension);
			copy.Add(key, extension);
		}

		Extensions = new ReadOnlyDictionary<string, IStateExtension>(copy);
		Revision = revision;
	}

	/// <summary>
	/// Розширення стану за їхніми ключами.
	/// </summary>
	public IReadOnlyDictionary<string, IStateExtension> Extensions { get; }

	/// <summary>
	/// Версія стану.
	/// </summary>
	public long Revision { get; }

	/// <summary>
	/// Типізовані властивості стану, які мають потрапити до його JSON-представлення.
	/// </summary>
	internal virtual IReadOnlyDictionary<string, object?> SerializationProperties =>
		new Dictionary<string, object?>(StringComparer.Ordinal);
}
