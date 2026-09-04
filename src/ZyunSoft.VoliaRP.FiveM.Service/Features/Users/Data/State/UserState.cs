using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;

using DomainState = ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.State;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;

/// <summary>
/// Типізований стан користувача.
/// </summary>
/// <remarks>
/// Створює типізований стан користувача.
/// </remarks>
/// <param name="lifecycle">Життєвий цикл користувача.</param>
/// <param name="extensions">Розширення стану.</param>
/// <param name="revision">Ревізія стану.</param>
public sealed class UserState(
	UserStateLifecycle lifecycle,
	IReadOnlyDictionary<string, IStateExtension> extensions,
	long revision = DomainState.InitialRevision) : DomainState(extensions, revision)
{
	internal const string LifecyclePropertyName = "lifecycle";
	internal static readonly IReadOnlySet<string> ReservedProperties =
		new HashSet<string>([LifecyclePropertyName], StringComparer.Ordinal);

	/// <summary>
	/// Поточний життєвий цикл користувача.
	/// </summary>
	public UserStateLifecycle Lifecycle { get; } = lifecycle;

	internal override IReadOnlyDictionary<string, object?> SerializationProperties =>
		new Dictionary<string, object?>(StringComparer.Ordinal)
		{
			[LifecyclePropertyName] = Lifecycle.ToString()
		};

	/// <summary>
	/// Початковий стан користувача після підключення.
	/// </summary>
	public static UserState Initial => new(
		UserStateLifecycle.CharacterSelection,
		new Dictionary<string, IStateExtension>());

	/// <summary>
	/// Створює нову версію стану з іншим життєвим циклом.
	/// </summary>
	/// <param name="lifecycle">Новий життєвий цикл.</param>
	/// <returns>Стан із новим життєвим циклом.</returns>
	public UserState WithLifecycle(UserStateLifecycle lifecycle)
	{
		return lifecycle == Lifecycle
			? this
			: new UserState(lifecycle, Extensions, Revision + 1);
	}
}
