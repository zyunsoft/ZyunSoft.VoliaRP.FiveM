using System.Globalization;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;

/// <summary>
/// Внутрішній ідентифікатор користувача.
/// </summary>
[JsonConverter(typeof(UserIdJsonConverter))]
public sealed record UserId
{
	/// <summary>
	/// Створює ідентифікатор користувача.
	/// </summary>
	/// <param name="value">Числове значення ідентифікатора.</param>
	public UserId(long value)
	{
		if (value <= 0)
		{
			throw new UserIdInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Числове значення ідентифікатора.
	/// </summary>
	public long Value { get; }

	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
